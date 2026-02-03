using System.Collections.Concurrent;
using System.Net;
using System.Net.WebSockets;
using System.Text;
using System.Text.Json;
using TWeight.RS232Bridge.Core.Interfaces;
using TWeight.RS232Bridge.Core.Models;

namespace TWeight.RS232Bridge.Service.Services;

/// <summary>
/// Service สำหรับ WebSocket Server
/// </summary>
public class WebSocketServerService : IWebSocketServerService
{
    private readonly ILogger<WebSocketServerService> _logger;
    private HttpListener? _httpListener;
    private readonly ConcurrentDictionary<string, WebSocket> _clients = new();
    private CancellationTokenSource? _serverCts;
    private Task? _serverTask;
    private WebSocketServerConfig? _config;
    private bool _disposed;
    private readonly JsonSerializerOptions _jsonOptions;
    
    public bool IsRunning => _httpListener?.IsListening ?? false;
    public int ClientCount => _clients.Count;
    
    public event EventHandler<string>? ClientConnected;
    public event EventHandler<string>? ClientDisconnected;

    public WebSocketServerService(ILogger<WebSocketServerService> logger)
    {
        _logger = logger;
        _jsonOptions = new JsonSerializerOptions
        {
            PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
            WriteIndented = false
        };
    }

    public async Task StartAsync(WebSocketServerConfig config, CancellationToken cancellationToken = default)
    {
        await StopAsync();
        
        _config = config;
        _serverCts = new CancellationTokenSource();
        
        var scheme = config.EnableSsl ? "https" : "http";
        var prefix = $"{scheme}://+:{config.Port}{config.Path}/";
        
        _httpListener = new HttpListener();
        _httpListener.Prefixes.Add(prefix);
        
        try
        {
            _httpListener.Start();
            _logger.LogInformation("WebSocket server started on {Prefix}", prefix);
            
            _serverTask = AcceptClientsAsync(_serverCts.Token);
        }
        catch (HttpListenerException ex)
        {
            _logger.LogWarning(ex, "Failed to start WebSocket server on port {Port}. Run as Admin or use: netsh http add urlacl url={Prefix} user=Everyone", config.Port, prefix);
            _httpListener = null;
            // Don't throw - allow app to continue without WebSocket
        }
    }

    public async Task StopAsync()
    {
        _serverCts?.Cancel();
        
        // Close all clients
        foreach (var kvp in _clients)
        {
            try
            {
                if (kvp.Value.State == WebSocketState.Open)
                {
                    await kvp.Value.CloseAsync(
                        WebSocketCloseStatus.NormalClosure,
                        "Server shutting down",
                        CancellationToken.None);
                }
                kvp.Value.Dispose();
            }
            catch { }
        }
        _clients.Clear();
        
        _httpListener?.Stop();
        _httpListener?.Close();
        _httpListener = null;
        
        if (_serverTask != null)
        {
            try
            {
                await _serverTask.WaitAsync(TimeSpan.FromSeconds(2));
            }
            catch { }
        }
        
        _serverCts?.Dispose();
        _serverCts = null;
        
        _logger.LogInformation("WebSocket server stopped");
    }

    private async Task AcceptClientsAsync(CancellationToken cancellationToken)
    {
        while (!cancellationToken.IsCancellationRequested && _httpListener?.IsListening == true)
        {
            try
            {
                var context = await _httpListener.GetContextAsync();
                
                if (context.Request.IsWebSocketRequest)
                {
                    _ = HandleWebSocketAsync(context, cancellationToken);
                }
                else
                {
                    // Return 400 for non-WebSocket requests
                    context.Response.StatusCode = 400;
                    context.Response.Close();
                }
            }
            catch (HttpListenerException) when (cancellationToken.IsCancellationRequested)
            {
                break;
            }
            catch (ObjectDisposedException)
            {
                break;
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error accepting WebSocket client");
            }
        }
    }

    private async Task HandleWebSocketAsync(HttpListenerContext context, CancellationToken cancellationToken)
    {
        var clientId = Guid.NewGuid().ToString("N")[..8];
        WebSocket? webSocket = null;
        
        try
        {
            var wsContext = await context.AcceptWebSocketAsync(subProtocol: null);
            webSocket = wsContext.WebSocket;
            
            _clients[clientId] = webSocket;
            _logger.LogInformation("Client {ClientId} connected from {RemoteEndPoint}", 
                clientId, context.Request.RemoteEndPoint);
            
            ClientConnected?.Invoke(this, clientId);
            
            // Send connection acknowledgment
            await SendToClientAsync(webSocket, new ConnectionStatusMessage
            {
                Status = "connected",
                Source = "bridge"
            }, cancellationToken);
            
            // Handle messages
            var buffer = new byte[4096];
            
            while (webSocket.State == WebSocketState.Open && !cancellationToken.IsCancellationRequested)
            {
                try
                {
                    var result = await webSocket.ReceiveAsync(
                        new ArraySegment<byte>(buffer), 
                        cancellationToken);
                    
                    if (result.MessageType == WebSocketMessageType.Close)
                    {
                        break;
                    }
                    
                    if (result.MessageType == WebSocketMessageType.Text)
                    {
                        var message = Encoding.UTF8.GetString(buffer, 0, result.Count);
                        await HandleMessageAsync(webSocket, message, cancellationToken);
                    }
                }
                catch (WebSocketException)
                {
                    break;
                }
            }
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error handling WebSocket client {ClientId}", clientId);
        }
        finally
        {
            _clients.TryRemove(clientId, out _);
            
            if (webSocket != null)
            {
                try
                {
                    if (webSocket.State == WebSocketState.Open)
                    {
                        await webSocket.CloseAsync(
                            WebSocketCloseStatus.NormalClosure,
                            "Connection closed",
                            CancellationToken.None);
                    }
                    webSocket.Dispose();
                }
                catch { }
            }
            
            _logger.LogInformation("Client {ClientId} disconnected", clientId);
            ClientDisconnected?.Invoke(this, clientId);
        }
    }

    private async Task HandleMessageAsync(WebSocket webSocket, string message, CancellationToken cancellationToken)
    {
        try
        {
            var doc = JsonDocument.Parse(message);
            var type = doc.RootElement.GetProperty("type").GetString();
            
            switch (type)
            {
                case "ping":
                    await SendToClientAsync(webSocket, new WebSocketMessage
                    {
                        Type = "pong",
                        Timestamp = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds()
                    }, cancellationToken);
                    break;
                    
                default:
                    _logger.LogDebug("Received message type: {Type}", type);
                    break;
            }
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "Error parsing message: {Message}", message);
        }
    }

    private async Task SendToClientAsync<T>(WebSocket webSocket, T message, CancellationToken cancellationToken)
    {
        if (webSocket.State != WebSocketState.Open) return;
        
        var json = JsonSerializer.Serialize(message, _jsonOptions);
        var bytes = Encoding.UTF8.GetBytes(json);
        
        await webSocket.SendAsync(
            new ArraySegment<byte>(bytes),
            WebSocketMessageType.Text,
            true,
            cancellationToken);
    }

    public async Task BroadcastAsync<T>(T message, CancellationToken cancellationToken = default)
    {
        var json = JsonSerializer.Serialize(message, _jsonOptions);
        var bytes = Encoding.UTF8.GetBytes(json);
        
        var tasks = new List<Task>();
        
        foreach (var kvp in _clients)
        {
            if (kvp.Value.State == WebSocketState.Open)
            {
                tasks.Add(Task.Run(async () =>
                {
                    try
                    {
                        await kvp.Value.SendAsync(
                            new ArraySegment<byte>(bytes),
                            WebSocketMessageType.Text,
                            true,
                            cancellationToken);
                    }
                    catch (Exception ex)
                    {
                        _logger.LogWarning(ex, "Error broadcasting to client {ClientId}", kvp.Key);
                    }
                }, cancellationToken));
            }
        }
        
        if (tasks.Count > 0)
        {
            await Task.WhenAll(tasks);
        }
    }

    public void Dispose()
    {
        if (_disposed) return;
        _disposed = true;
        
        StopAsync().GetAwaiter().GetResult();
        GC.SuppressFinalize(this);
    }
}
