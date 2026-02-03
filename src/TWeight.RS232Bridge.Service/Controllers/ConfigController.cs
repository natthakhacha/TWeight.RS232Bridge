using Microsoft.AspNetCore.Mvc;
using TWeight.RS232Bridge.Core.Interfaces;
using TWeight.RS232Bridge.Core.Models;

namespace TWeight.RS232Bridge.Service.Controllers;

/// <summary>
/// API สำหรับจัดการ Configuration
/// </summary>
[ApiController]
[Route("api/[controller]")]
public class ConfigController : ControllerBase
{
    private readonly IConfigurationService _configService;
    private readonly IBridgeService _bridgeService;
    private readonly ILogger<ConfigController> _logger;

    public ConfigController(
        IConfigurationService configService,
        IBridgeService bridgeService,
        ILogger<ConfigController> logger)
    {
        _configService = configService;
        _bridgeService = bridgeService;
        _logger = logger;
    }

    /// <summary>
    /// ดึงการตั้งค่าทั้งหมด
    /// </summary>
    [HttpGet]
    public ActionResult<BridgeConfiguration> GetConfiguration()
    {
        return Ok(_configService.GetConfiguration());
    }

    /// <summary>
    /// อัพเดทการตั้งค่าทั้งหมด
    /// </summary>
    [HttpPut]
    public async Task<ActionResult<BridgeConfiguration>> UpdateConfiguration(
        [FromBody] BridgeConfiguration config,
        [FromQuery] bool restart = false)
    {
        try
        {
            await _configService.SaveConfigurationAsync(config);
            _logger.LogInformation("Configuration updated");
            
            if (restart)
            {
                _ = Task.Run(async () =>
                {
                    await Task.Delay(500);
                    await _bridgeService.RestartAsync();
                });
            }
            
            return Ok(config);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error updating configuration");
            return BadRequest(new { message = ex.Message });
        }
    }

    /// <summary>
    /// ดึงการตั้งค่า Serial Port
    /// </summary>
    [HttpGet("serial")]
    public ActionResult<SerialPortConfig> GetSerialConfig()
    {
        return Ok(_configService.GetConfiguration().Serial);
    }

    /// <summary>
    /// อัพเดทการตั้งค่า Serial Port
    /// </summary>
    [HttpPut("serial")]
    public async Task<ActionResult<SerialPortConfig>> UpdateSerialConfig(
        [FromBody] SerialPortConfig serialConfig,
        [FromQuery] bool restart = false)
    {
        try
        {
            var config = _configService.GetConfiguration();
            config.Serial = serialConfig;
            await _configService.SaveConfigurationAsync(config);
            _logger.LogInformation("Serial configuration updated");
            
            if (restart)
            {
                _ = Task.Run(async () =>
                {
                    await Task.Delay(500);
                    await _bridgeService.RestartAsync();
                });
            }
            
            return Ok(serialConfig);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error updating serial configuration");
            return BadRequest(new { message = ex.Message });
        }
    }

    /// <summary>
    /// ดึงการตั้งค่า WebSocket
    /// </summary>
    [HttpGet("websocket")]
    public ActionResult<WebSocketServerConfig> GetWebSocketConfig()
    {
        return Ok(_configService.GetConfiguration().WebSocket);
    }

    /// <summary>
    /// อัพเดทการตั้งค่า WebSocket
    /// </summary>
    [HttpPut("websocket")]
    public async Task<ActionResult<WebSocketServerConfig>> UpdateWebSocketConfig(
        [FromBody] WebSocketServerConfig wsConfig,
        [FromQuery] bool restart = false)
    {
        try
        {
            var config = _configService.GetConfiguration();
            config.WebSocket = wsConfig;
            await _configService.SaveConfigurationAsync(config);
            _logger.LogInformation("WebSocket configuration updated");
            
            if (restart)
            {
                _ = Task.Run(async () =>
                {
                    await Task.Delay(500);
                    await _bridgeService.RestartAsync();
                });
            }
            
            return Ok(wsConfig);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error updating WebSocket configuration");
            return BadRequest(new { message = ex.Message });
        }
    }

    /// <summary>
    /// ดึงการตั้งค่า Parser
    /// </summary>
    [HttpGet("parser")]
    public ActionResult<WeightParserConfig> GetParserConfig()
    {
        return Ok(_configService.GetConfiguration().Serial.Parser);
    }

    /// <summary>
    /// อัพเดทการตั้งค่า Parser
    /// </summary>
    [HttpPut("parser")]
    public async Task<ActionResult<WeightParserConfig>> UpdateParserConfig(
        [FromBody] WeightParserConfig parserConfig,
        [FromQuery] bool restart = false)
    {
        try
        {
            var config = _configService.GetConfiguration();
            config.Serial.Parser = parserConfig;
            await _configService.SaveConfigurationAsync(config);
            _logger.LogInformation("Parser configuration updated");
            
            if (restart)
            {
                _ = Task.Run(async () =>
                {
                    await Task.Delay(500);
                    await _bridgeService.RestartAsync();
                });
            }
            
            return Ok(parserConfig);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error updating parser configuration");
            return BadRequest(new { message = ex.Message });
        }
    }

    /// <summary>
    /// โหลดการตั้งค่าใหม่จากไฟล์
    /// </summary>
    [HttpPost("reload")]
    public async Task<ActionResult<BridgeConfiguration>> ReloadConfiguration()
    {
        try
        {
            var config = await _configService.LoadConfigurationAsync();
            _logger.LogInformation("Configuration reloaded from file");
            return Ok(config);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error reloading configuration");
            return BadRequest(new { message = ex.Message });
        }
    }
}
