using Serilog;
using System.Text.Json.Serialization;
using System.Security.Cryptography.X509Certificates;
using TWeight.RS232Bridge.Service;
using TWeight.RS232Bridge.Service.Services;
using TWeight.RS232Bridge.Core.Interfaces;
using TWeight.RS232Bridge.Core.Models;

// Set content root to the directory containing the executable (important for Windows Service)
var contentRoot = Path.GetDirectoryName(System.Reflection.Assembly.GetExecutingAssembly().Location) ?? Environment.CurrentDirectory;
Directory.SetCurrentDirectory(contentRoot);

// Configure Serilog early
Log.Logger = new LoggerConfiguration()
    .MinimumLevel.Information()
    .WriteTo.Console(outputTemplate: "[{Timestamp:HH:mm:ss} {Level:u3}] {Message:lj}{NewLine}{Exception}")
    .WriteTo.File(Path.Combine(contentRoot, "logs", "bridge-.log"), rollingInterval: RollingInterval.Day, retainedFileCountLimit: 30)
    .CreateLogger();

try
{
    Log.Information("Starting TWeight RS232 Bridge Service...");
    Log.Information("Content root: {ContentRoot}", contentRoot);
    
    var builder = WebApplication.CreateBuilder(new WebApplicationOptions
    {
        Args = args,
        ContentRootPath = contentRoot
    });
    
    // Use Serilog
    builder.Host.UseSerilog();
    
    // Add Windows Service support
    builder.Services.AddWindowsService(options =>
    {
        options.ServiceName = "TWeight RS232 Bridge";
    });
    
    // Register configuration
    builder.Services.Configure<BridgeConfiguration>(
        builder.Configuration.GetSection("Bridge"));
    
    // Register services
    builder.Services.AddSingleton<IConfigurationService, ConfigurationService>();
    builder.Services.AddSingleton<ISerialPortService, SerialPortService>();
    builder.Services.AddSingleton<IWebSocketServerService, WebSocketServerService>();
    builder.Services.AddSingleton<IBridgeService, BridgeService>();
    
    // Add the worker
    builder.Services.AddHostedService<BridgeWorker>();
    
    // Add Web API
    builder.Services.AddControllers()
        .AddJsonOptions(options =>
        {
            options.JsonSerializerOptions.PropertyNamingPolicy = System.Text.Json.JsonNamingPolicy.CamelCase;
            options.JsonSerializerOptions.WriteIndented = true;
            options.JsonSerializerOptions.Converters.Add(new JsonStringEnumConverter());
        });
    
    builder.Services.AddEndpointsApiExplorer();
    builder.Services.AddSwaggerGen(c =>
    {
        c.SwaggerDoc("v1", new() 
        { 
            Title = "TWeight RS232 Bridge API", 
            Version = "v1",
            Description = "API for managing RS232 to WebSocket Bridge"
        });
    });
    
    // Add CORS
    builder.Services.AddCors(options =>
    {
        options.AddDefaultPolicy(policy =>
        {
            var corsOrigins = builder.Configuration.GetSection("Bridge:WebApi:CorsOrigins").Get<string[]>() ?? new[] { "*" };
            if (corsOrigins.Contains("*"))
            {
                policy.AllowAnyOrigin().AllowAnyMethod().AllowAnyHeader();
            }
            else
            {
                policy.WithOrigins(corsOrigins).AllowAnyMethod().AllowAnyHeader();
            }
        });
    });
    
    // Configure Kestrel with HTTP/HTTPS support
    var webApiPort = builder.Configuration.GetValue<int>("Bridge:WebApi:Port", 5080);
    var httpsPort = builder.Configuration.GetValue<int>("Bridge:WebApi:HttpsPort", 5443);
    var enableSsl = builder.Configuration.GetValue<bool>("Bridge:WebApi:EnableSsl", false);
    var certPath = builder.Configuration.GetValue<string>("Bridge:WebApi:CertificatePath");
    var certPassword = builder.Configuration.GetValue<string>("Bridge:WebApi:CertificatePassword");
    
    // Check for certificate in certs folder if not specified
    if (string.IsNullOrEmpty(certPath))
    {
        var defaultCertPath = Path.Combine(contentRoot, "certs", "server.pfx");
        if (File.Exists(defaultCertPath))
        {
            certPath = defaultCertPath;
            certPassword = certPassword ?? "TWeight2026";
            Log.Information("Found certificate at default location: {CertPath}", certPath);
        }
    }
    
    builder.WebHost.ConfigureKestrel(serverOptions =>
    {
        // Always listen on HTTP
        serverOptions.ListenAnyIP(webApiPort);
        Log.Information("HTTP listening on port {Port}", webApiPort);
        
        // Add HTTPS if certificate is available
        if (!string.IsNullOrEmpty(certPath) && File.Exists(certPath))
        {
            try
            {
                serverOptions.ListenAnyIP(httpsPort, listenOptions =>
                {
                    Log.Information("Loading SSL certificate from {CertPath}", certPath);
                    var cert = string.IsNullOrEmpty(certPassword)
                        ? new X509Certificate2(certPath)
                        : new X509Certificate2(certPath, certPassword);
                    listenOptions.UseHttps(cert);
                });
                Log.Information("HTTPS listening on port {Port}", httpsPort);
            }
            catch (Exception ex)
            {
                Log.Warning(ex, "Failed to load SSL certificate, HTTPS disabled");
            }
        }
        else if (enableSsl)
        {
            Log.Warning("SSL enabled but no certificate found at {CertPath}. HTTPS disabled.", certPath ?? "(not specified)");
        }
    });
    
    Log.Information("Web API configured - HTTP:{HttpPort}, HTTPS:{HttpsEnabled}", webApiPort, enableSsl ? $"{httpsPort}" : "disabled");
    
    var app = builder.Build();
    
    // Configure HTTP pipeline
    app.UseCors();
    
    // Enable WebSockets
    app.UseWebSockets();
    
    // Map WebSocket endpoint
    app.Map("/ws", async context =>
    {
        if (context.WebSockets.IsWebSocketRequest)
        {
            var webSocket = await context.WebSockets.AcceptWebSocketAsync();
            var bridgeService = context.RequestServices.GetRequiredService<IBridgeService>();
            await bridgeService.HandleWebSocketAsync(webSocket, context.RequestAborted);
        }
        else
        {
            context.Response.StatusCode = 400;
        }
    });
    
    // Swagger
    var enableSwagger = builder.Configuration.GetValue<bool>("Bridge:WebApi:EnableSwagger", true);
    if (enableSwagger)
    {
        app.UseSwagger();
        app.UseSwaggerUI(c =>
        {
            c.SwaggerEndpoint("/swagger/v1/swagger.json", "TWeight RS232 Bridge API v1");
            c.RoutePrefix = "swagger";
        });
    }
    
    // Serve static files (Web UI)
    app.UseDefaultFiles();
    app.UseStaticFiles();
    
    // Map controllers
    app.MapControllers();
    
    // Fallback to index.html for SPA
    app.MapFallbackToFile("index.html");
    
    await app.RunAsync();
}
catch (Exception ex)
{
    Log.Fatal(ex, "Application terminated unexpectedly");
}
finally
{
    Log.CloseAndFlush();
}
