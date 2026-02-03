using TWeight.RS232Bridge.Core.Interfaces;
using TWeight.RS232Bridge.Core.Models;

namespace TWeight.RS232Bridge.Service;

/// <summary>
/// Background Worker สำหรับ Bridge Service
/// </summary>
public class BridgeWorker : BackgroundService
{
    private readonly ILogger<BridgeWorker> _logger;
    private readonly IBridgeService _bridgeService;
    private readonly IConfigurationService _configService;

    public BridgeWorker(
        ILogger<BridgeWorker> logger,
        IBridgeService bridgeService,
        IConfigurationService configService)
    {
        _logger = logger;
        _bridgeService = bridgeService;
        _configService = configService;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        _logger.LogInformation("TWeight RS232 Bridge Worker starting...");

        try
        {
            // Start the bridge
            await _bridgeService.StartAsync(stoppingToken);
            
            _logger.LogInformation("Bridge started successfully");

            // Keep running until stopped
            while (!stoppingToken.IsCancellationRequested)
            {
                // Heartbeat log every 5 minutes
                await Task.Delay(TimeSpan.FromMinutes(5), stoppingToken);
                
                var status = _bridgeService.GetStatus();
                _logger.LogDebug(
                    "Bridge Status - Serial: {SerialConnected}, Clients: {ClientCount}, Last Weight: {LastWeight}",
                    status.SerialConnected,
                    status.WebSocketClientCount,
                    status.LastWeight?.Weight);
            }
        }
        catch (OperationCanceledException)
        {
            _logger.LogInformation("Bridge Worker stopping due to cancellation");
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Bridge Worker encountered an error");
            throw;
        }
        finally
        {
            await _bridgeService.StopAsync();
            _logger.LogInformation("Bridge Worker stopped");
        }
    }

    public override async Task StopAsync(CancellationToken cancellationToken)
    {
        _logger.LogInformation("TWeight RS232 Bridge Worker stopping...");
        await base.StopAsync(cancellationToken);
    }
}
