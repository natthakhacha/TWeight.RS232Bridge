using Microsoft.AspNetCore.Mvc;
using TWeight.RS232Bridge.Core.Interfaces;
using TWeight.RS232Bridge.Core.Models;

namespace TWeight.RS232Bridge.Service.Controllers;

/// <summary>
/// API สำหรับดูสถานะของ Bridge Service
/// </summary>
[ApiController]
[Route("api/[controller]")]
public class StatusController : ControllerBase
{
    private readonly IBridgeService _bridgeService;
    private readonly ISerialPortService _serialService;
    private readonly IWebSocketServerService _wsService;
    private readonly ILogger<StatusController> _logger;

    public StatusController(
        IBridgeService bridgeService,
        ISerialPortService serialService,
        IWebSocketServerService wsService,
        ILogger<StatusController> logger)
    {
        _bridgeService = bridgeService;
        _serialService = serialService;
        _wsService = wsService;
        _logger = logger;
    }

    /// <summary>
    /// ดึงสถานะรวมของ Bridge
    /// </summary>
    [HttpGet]
    public ActionResult<ServiceStatus> GetStatus()
    {
        return Ok(_bridgeService.GetStatus());
    }

    /// <summary>
    /// ดึงข้อมูลน้ำหนักล่าสุด
    /// </summary>
    [HttpGet("weight")]
    public ActionResult<WeightData?> GetLastWeight()
    {
        var weight = _bridgeService.LastWeight;
        if (weight == null)
        {
            return NotFound(new { message = "No weight data available" });
        }
        return Ok(weight);
    }

    /// <summary>
    /// ดึงรายชื่อ Serial Ports ที่มีในระบบ
    /// </summary>
    [HttpGet("ports")]
    public ActionResult<string[]> GetAvailablePorts()
    {
        return Ok(_serialService.GetAvailablePorts());
    }

    /// <summary>
    /// ตรวจสอบสุขภาพของ Service
    /// </summary>
    [HttpGet("health")]
    public ActionResult GetHealth()
    {
        var status = _bridgeService.GetStatus();
        
        return Ok(new
        {
            status = status.ServiceState == "Running" ? "healthy" : "unhealthy",
            service = status.ServiceState,
            serial = status.SerialConnected ? "connected" : "disconnected",
            websocket = new
            {
                running = _wsService.IsRunning,
                clients = _wsService.ClientCount
            },
            uptime = status.Uptime.ToString(@"d\.hh\:mm\:ss"),
            version = "1.0.0"
        });
    }
}
