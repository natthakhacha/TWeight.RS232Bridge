using System.Net.WebSockets;
using System.Text;
using System.Text.Json;
using TWeight.RS232Bridge.Core.Interfaces;
using TWeight.RS232Bridge.Core.Models;

namespace TWeight.RS232Bridge.Service.Services;

/// <summary>
/// Main Bridge Service ที่ประสานงาน Serial Port และ WebSocket
/// </summary>
public class BridgeService : IBridgeService
{
    private readonly ILogger<BridgeService> _logger;
    private readonly ISerialPortService _serialService;
    private readonly IWebSocketServerService _wsService;
    private readonly IConfigurationService _configService;
    
    private DateTime _startTime;
    private WeightData? _lastWeight;
    private DateTime? _lastWeightReceived;
    private readonly List<string> _errors = new();
    private bool _isRunning;
    private readonly List<WebSocket> _webSockets = new();
    private readonly object _wsLock = new();

    public WeightData? LastWeight => _lastWeight;

    public BridgeService(
        ILogger<BridgeService> logger,
        ISerialPortService serialService,
        IWebSocketServerService wsService,
        IConfigurationService configService)
    {
        _logger = logger;
        _serialService = serialService;
        _wsService = wsService;
        _configService = configService;
        
        // Subscribe to events
        _serialService.WeightReceived += OnWeightReceived;
        _serialService.ErrorOccurred += OnSerialError;
        _wsService.ClientConnected += OnClientConnected;
        _wsService.ClientDisconnected += OnClientDisconnected;
    }

    public ServiceStatus GetStatus()
    {
        return new ServiceStatus
        {
            ServiceState = _isRunning ? "Running" : "Stopped",
            SerialConnected = _serialService.IsConnected,
            SerialPort = _serialService.CurrentPort,
            WebSocketClientCount = _wsService.ClientCount,
            LastWeightReceived = _lastWeightReceived,
            LastWeight = _lastWeight,
            StartTime = _startTime,
            Errors = _errors.TakeLast(10).ToList()
        };
    }

    public async Task StartAsync(CancellationToken cancellationToken = default)
    {
        _logger.LogInformation("Starting Bridge Service...");
        _startTime = DateTime.UtcNow;
        _errors.Clear();
        
        var config = _configService.GetConfiguration();
        
        // Start WebSocket server (non-blocking, errors won't crash app)
        if (config.WebSocket.Enabled)
        {
            try
            {
                await _wsService.StartAsync(config.WebSocket, cancellationToken);
                _logger.LogInformation("WebSocket server started on port {Port}", config.WebSocket.Port);
            }
            catch (Exception ex)
            {
                _logger.LogWarning(ex, "WebSocket server failed to start (non-fatal). Clients can still use API.");
                _errors.Add($"WebSocket: {ex.Message}");
            }
        }
        
        // Connect to Serial Port (non-blocking)
        if (config.Serial.Enabled)
        {
            try
            {
                var connected = await _serialService.ConnectAsync(config.Serial, cancellationToken);
                if (connected)
                {
                    _logger.LogInformation("Serial port {Port} connected", config.Serial.Port);
                }
                else
                {
                    _logger.LogWarning("Failed to connect to serial port {Port}", config.Serial.Port);
                    _errors.Add($"Failed to connect to serial port {config.Serial.Port}");
                }
            }
            catch (Exception ex)
            {
                _logger.LogWarning(ex, "Serial port connection failed (non-fatal)");
                _errors.Add($"Serial: {ex.Message}");
            }
        }
        
        _isRunning = true;
        _logger.LogInformation("Bridge Service started successfully");
    }

    public async Task StopAsync()
    {
        _logger.LogInformation("Stopping Bridge Service...");
        _isRunning = false;
        
        try
        {
            await _serialService.DisconnectAsync();
            await _wsService.StopAsync();
            
            _logger.LogInformation("Bridge Service stopped");
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error stopping Bridge Service");
        }
    }

    public async Task RestartAsync(CancellationToken cancellationToken = default)
    {
        await StopAsync();
        await Task.Delay(1000, cancellationToken);
        await StartAsync(cancellationToken);
    }

    private async void OnWeightReceived(object? sender, WeightData weight)
    {
        _lastWeight = weight;
        _lastWeightReceived = DateTime.UtcNow;
        
        var config = _configService.GetConfiguration();
        
        // Broadcast to all WebSocket clients
        var message = new WeightUpdateMessage
        {
            Data = weight,
            Source = config.Serial.Port,
            Timestamp = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds()
        };
        
        try
        {
            // Broadcast to HttpListener-based WebSocket clients
            await _wsService.BroadcastAsync(message);
            
            // Broadcast to ASP.NET Core WebSocket clients
            await BroadcastToAspNetWebSocketsAsync(weight);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error broadcasting weight update");
        }
    }

    private void OnSerialError(object? sender, string error)
    {
        _logger.LogWarning("Serial error: {Error}", error);
        _errors.Add($"Serial: {error}");
        
        // Keep only last 100 errors
        while (_errors.Count > 100)
        {
            _errors.RemoveAt(0);
        }
    }

    private async void OnClientConnected(object? sender, string clientId)
    {
        _logger.LogDebug("Client {ClientId} connected, total: {Count}", clientId, _wsService.ClientCount);
        
        // Send last weight to new client
        if (_lastWeight != null)
        {
            var config = _configService.GetConfiguration();
            var message = new WeightUpdateMessage
            {
                Data = _lastWeight,
                Source = config.Serial.Port,
                Timestamp = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds()
            };
            
            try
            {
                await _wsService.BroadcastAsync(message);
            }
            catch { }
        }
    }

    private void OnClientDisconnected(object? sender, string clientId)
    {
        _logger.LogDebug("Client {ClientId} disconnected, remaining: {Count}", clientId, _wsService.ClientCount);
    }
    
    /// <summary>
    /// Handle ASP.NET Core WebSocket connection (ใช้ port เดียวกับ Web API)
    /// </summary>
    public async Task HandleWebSocketAsync(WebSocket webSocket, CancellationToken cancellationToken = default)
    {
        var clientId = Guid.NewGuid().ToString("N")[..8];
        _logger.LogInformation("ASP.NET WebSocket client {ClientId} connected", clientId);
        
        lock (_wsLock)
        {
            _webSockets.Add(webSocket);
        }
        
        // Send last weight immediately
        if (_lastWeight != null)
        {
            await SendToWebSocketAsync(webSocket, _lastWeight, cancellationToken);
        }
        
        try
        {
            var buffer = new byte[1024];
            while (webSocket.State == WebSocketState.Open && !cancellationToken.IsCancellationRequested)
            {
                var result = await webSocket.ReceiveAsync(new ArraySegment<byte>(buffer), cancellationToken);
                
                if (result.MessageType == WebSocketMessageType.Close)
                {
                    break;
                }
                
                // Handle ping/pong or commands if needed
            }
        }
        catch (WebSocketException ex) when (ex.WebSocketErrorCode == WebSocketError.ConnectionClosedPrematurely)
        {
            // Normal disconnect
        }
        catch (OperationCanceledException)
        {
            // Cancellation requested
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "WebSocket error for client {ClientId}", clientId);
        }
        finally
        {
            lock (_wsLock)
            {
                _webSockets.Remove(webSocket);
            }
            
            _logger.LogInformation("ASP.NET WebSocket client {ClientId} disconnected, remaining: {Count}", 
                clientId, _webSockets.Count);
            
            if (webSocket.State == WebSocketState.Open)
            {
                await webSocket.CloseAsync(WebSocketCloseStatus.NormalClosure, "Closing", CancellationToken.None);
            }
        }
    }
    
    private async Task SendToWebSocketAsync(WebSocket webSocket, WeightData weight, CancellationToken cancellationToken)
    {
        try
        {
            var message = new WeightUpdateMessage
            {
                Data = weight,
                Source = _configService.GetConfiguration().Serial.Port,
                Timestamp = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds()
            };
            
            var json = JsonSerializer.Serialize(message, new JsonSerializerOptions 
            { 
                PropertyNamingPolicy = JsonNamingPolicy.CamelCase 
            });
            var bytes = Encoding.UTF8.GetBytes(json);
            
            await webSocket.SendAsync(new ArraySegment<byte>(bytes), WebSocketMessageType.Text, true, cancellationToken);
        }
        catch { }
    }
    
    private async Task BroadcastToAspNetWebSocketsAsync(WeightData weight)
    {
        List<WebSocket> sockets;
        lock (_wsLock)
        {
            sockets = _webSockets.Where(ws => ws.State == WebSocketState.Open).ToList();
        }
        
        var tasks = sockets.Select(ws => SendToWebSocketAsync(ws, weight, CancellationToken.None));
        await Task.WhenAll(tasks);
    }
}
