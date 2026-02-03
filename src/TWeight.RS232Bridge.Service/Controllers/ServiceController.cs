using Microsoft.AspNetCore.Mvc;
using TWeight.RS232Bridge.Core.Interfaces;

namespace TWeight.RS232Bridge.Service.Controllers;

/// <summary>
/// API สำหรับควบคุม Bridge Service
/// </summary>
[ApiController]
[Route("api/[controller]")]
public class ServiceController : ControllerBase
{
    private readonly IBridgeService _bridgeService;
    private readonly ISerialPortService _serialService;
    private readonly IConfigurationService _configService;
    private readonly ILogger<ServiceController> _logger;

    public ServiceController(
        IBridgeService bridgeService,
        ISerialPortService serialService,
        IConfigurationService configService,
        ILogger<ServiceController> logger)
    {
        _bridgeService = bridgeService;
        _serialService = serialService;
        _configService = configService;
        _logger = logger;
    }

    /// <summary>
    /// Restart Bridge Service
    /// </summary>
    [HttpPost("restart")]
    public async Task<ActionResult> RestartService()
    {
        try
        {
            _logger.LogInformation("Restart requested via API");
            
            // Start restart in background
            _ = Task.Run(async () =>
            {
                await Task.Delay(500); // Give time for response
                await _bridgeService.RestartAsync();
            });
            
            return Ok(new { message = "Service restart initiated" });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error restarting service");
            return BadRequest(new { message = ex.Message });
        }
    }

    /// <summary>
    /// เชื่อมต่อ Serial Port ใหม่
    /// </summary>
    [HttpPost("serial/reconnect")]
    public async Task<ActionResult> ReconnectSerial()
    {
        try
        {
            var config = _configService.GetConfiguration();
            
            await _serialService.DisconnectAsync();
            var connected = await _serialService.ConnectAsync(config.Serial);
            
            if (connected)
            {
                _logger.LogInformation("Serial port reconnected successfully");
                return Ok(new { message = "Serial port reconnected", port = config.Serial.Port });
            }
            else
            {
                return BadRequest(new { message = "Failed to reconnect serial port" });
            }
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error reconnecting serial port");
            return BadRequest(new { message = ex.Message });
        }
    }

    /// <summary>
    /// ตัดการเชื่อมต่อ Serial Port
    /// </summary>
    [HttpPost("serial/disconnect")]
    public async Task<ActionResult> DisconnectSerial()
    {
        try
        {
            await _serialService.DisconnectAsync();
            _logger.LogInformation("Serial port disconnected via API");
            return Ok(new { message = "Serial port disconnected" });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error disconnecting serial port");
            return BadRequest(new { message = ex.Message });
        }
    }

    /// <summary>
    /// ทดสอบ Serial Port โดยไม่บันทึก config
    /// </summary>
    [HttpPost("serial/test")]
    public async Task<ActionResult> TestSerialPort([FromBody] TestSerialRequest request)
    {
        try
        {
            var testConfig = new Core.Models.SerialPortConfig
            {
                Port = request.Port,
                BaudRate = request.BaudRate,
                DataBits = request.DataBits,
                StopBits = request.StopBits,
                Parity = request.Parity,
                ReadTimeout = 2000,
                WriteTimeout = 2000
            };
            
            // Try to open port briefly
            using var testPort = new System.IO.Ports.SerialPort
            {
                PortName = testConfig.Port,
                BaudRate = testConfig.BaudRate,
                DataBits = testConfig.DataBits,
                StopBits = testConfig.StopBits,
                Parity = testConfig.Parity
            };
            
            testPort.Open();
            await Task.Delay(500);
            
            var result = new
            {
                success = true,
                message = $"Successfully connected to {request.Port}",
                bytesAvailable = testPort.BytesToRead
            };
            
            testPort.Close();
            
            return Ok(result);
        }
        catch (Exception ex)
        {
            return Ok(new
            {
                success = false,
                message = $"Failed to connect: {ex.Message}"
            });
        }
    }

    /// <summary>
    /// จับข้อมูล Raw Data จาก Serial Port สำหรับ Auto-detect Parser
    /// </summary>
    [HttpPost("serial/capture")]
    public async Task<ActionResult> CaptureRawData([FromBody] CaptureRequest? request)
    {
        try
        {
            var config = _configService.GetConfiguration();
            var duration = request?.DurationMs ?? 3000;
            var maxLines = request?.MaxLines ?? 10;
            
            // ใช้ port ที่ระบุหรือ port ปัจจุบัน
            var portName = request?.Port ?? config.Serial.Port;
            var baudRate = request?.BaudRate ?? config.Serial.BaudRate;
            
            var capturedLines = new List<string>();
            var startTime = DateTime.Now;
            
            using var capturePort = new System.IO.Ports.SerialPort
            {
                PortName = portName,
                BaudRate = baudRate,
                DataBits = config.Serial.DataBits,
                StopBits = config.Serial.StopBits,
                Parity = config.Serial.Parity,
                ReadTimeout = 1000,
                NewLine = "\r\n"
            };
            
            // ถ้า serial port หลักกำลังใช้งานอยู่ ให้ disconnect ก่อน
            var wasConnected = _serialService.IsConnected;
            if (wasConnected && _serialService.CurrentPort == portName)
            {
                await _serialService.DisconnectAsync();
                await Task.Delay(200);
            }
            
            capturePort.Open();
            capturePort.DiscardInBuffer();
            
            _logger.LogInformation("Starting raw data capture from {Port} for {Duration}ms", portName, duration);
            
            // Capture data for specified duration
            while ((DateTime.Now - startTime).TotalMilliseconds < duration && capturedLines.Count < maxLines)
            {
                try
                {
                    if (capturePort.BytesToRead > 0)
                    {
                        var line = capturePort.ReadLine().Trim();
                        if (!string.IsNullOrWhiteSpace(line))
                        {
                            capturedLines.Add(line);
                            _logger.LogDebug("Captured: {Line}", line);
                        }
                    }
                    else
                    {
                        await Task.Delay(50);
                    }
                }
                catch (TimeoutException)
                {
                    // Continue waiting
                }
            }
            
            capturePort.Close();
            
            // Reconnect if was connected before
            if (wasConnected)
            {
                await _serialService.ConnectAsync(config.Serial);
            }
            
            // Auto-detect parser pattern
            var detectedPattern = AutoDetectPattern(capturedLines);
            
            _logger.LogInformation("Captured {Count} lines, detected pattern: {Pattern}", 
                capturedLines.Count, detectedPattern?.Pattern ?? "none");
            
            return Ok(new CaptureResult
            {
                Success = capturedLines.Count > 0,
                CapturedLines = capturedLines,
                SampleCount = capturedLines.Count,
                DetectedPattern = detectedPattern,
                Message = capturedLines.Count > 0 
                    ? $"Captured {capturedLines.Count} samples from {portName}" 
                    : "No data received. Check connection and scale."
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error capturing raw data");
            return Ok(new CaptureResult
            {
                Success = false,
                Message = $"Capture failed: {ex.Message}"
            });
        }
    }

    /// <summary>
    /// Auto-detect parser pattern จากข้อมูลที่ capture มา
    /// </summary>
    private DetectedParserPattern? AutoDetectPattern(List<string> samples)
    {
        if (samples.Count == 0) return null;
        
        // รูปแบบที่รู้จัก (Known patterns)
        var knownPatterns = new List<(string Name, string Pattern, int WeightGroup, int UnitGroup, string StablePattern)>
        {
            // GS format: GS00,S,A,L,L,Z,-00.005
            ("GS Format", @"GS\d+,([A-Z]),([A-Z]),([A-Z]),([A-Z]),([A-Z]),([+-]?\d+\.?\d*)", 6, 0, "ST"),
            // Toledo/Mettler: ST,GS,+00012.50 kg
            ("Toledo/Mettler", @"(ST|US),\s*[A-Z]{2},\s*([+-]?\d+\.?\d*)\s*(kg|g|lb)?", 2, 3, "ST"),
            // Simple weight: +123.45 kg or -123.45kg
            ("Simple Weight", @"([+-]?\d+\.?\d*)\s*(kg|g|lb|KG|G|LB)?", 1, 2, ""),
            // AND/A&D: ST,+00123.45 g
            ("A&D Format", @"(ST|US),([+-]?\d+\.?\d*)\s*(kg|g|lb)?", 2, 3, "ST"),
            // Ohaus: 123.45 g ST
            ("Ohaus Format", @"(\d+\.?\d*)\s*(kg|g|lb)?\s*(ST|S)?", 1, 2, "ST"),
            // Rice Lake: N +00123.45 lb
            ("Rice Lake", @"[A-Z]\s*([+-]?\d+\.?\d*)\s*(kg|g|lb)?", 1, 2, ""),
            // Digi/Teraoka: 01234.5kg
            ("Digi Format", @"(\d+\.?\d*)(kg|g|lb)", 1, 2, ""),
        };
        
        // ลองแต่ละ pattern กับ samples
        foreach (var (name, pattern, weightGroup, unitGroup, stablePattern) in knownPatterns)
        {
            try
            {
                var regex = new System.Text.RegularExpressions.Regex(pattern, 
                    System.Text.RegularExpressions.RegexOptions.IgnoreCase);
                
                int matchCount = 0;
                string? sampleMatch = null;
                double? sampleWeight = null;
                
                foreach (var sample in samples)
                {
                    var match = regex.Match(sample);
                    if (match.Success && match.Groups.Count > weightGroup)
                    {
                        if (double.TryParse(match.Groups[weightGroup].Value, out var weight))
                        {
                            matchCount++;
                            sampleMatch ??= sample;
                            sampleWeight ??= weight;
                        }
                    }
                }
                
                // ถ้า match อย่างน้อย 50% ของ samples
                if (matchCount > 0 && (double)matchCount / samples.Count >= 0.5)
                {
                    return new DetectedParserPattern
                    {
                        Pattern = pattern,
                        WeightGroup = weightGroup,
                        UnitGroup = unitGroup,
                        StablePattern = stablePattern,
                        PatternName = name,
                        MatchCount = matchCount,
                        TotalSamples = samples.Count,
                        SampleMatch = sampleMatch,
                        ExtractedWeight = sampleWeight,
                        Confidence = (double)matchCount / samples.Count * 100
                    };
                }
            }
            catch
            {
                // Skip invalid patterns
            }
        }
        
        // ถ้าไม่ match กับ known pattern ลองสร้าง generic pattern
        return TryCreateGenericPattern(samples);
    }

    private DetectedParserPattern? TryCreateGenericPattern(List<string> samples)
    {
        // ลอง extract ตัวเลขจาก sample แรก
        var firstSample = samples.FirstOrDefault();
        if (string.IsNullOrEmpty(firstSample)) return null;
        
        var numberRegex = new System.Text.RegularExpressions.Regex(@"([+-]?\d+\.?\d*)");
        var match = numberRegex.Match(firstSample);
        
        if (match.Success)
        {
            // ใช้ generic pattern
            return new DetectedParserPattern
            {
                Pattern = @"([+-]?\d+\.?\d*)\s*(kg|g|lb)?",
                WeightGroup = 1,
                UnitGroup = 2,
                StablePattern = "",
                PatternName = "Generic Number",
                MatchCount = samples.Count,
                TotalSamples = samples.Count,
                SampleMatch = firstSample,
                ExtractedWeight = double.TryParse(match.Groups[1].Value, out var w) ? w : null,
                Confidence = 50
            };
        }
        
        return null;
    }
}

/// <summary>
/// Request สำหรับทดสอบ Serial Port
/// </summary>
public class TestSerialRequest
{
    public string Port { get; set; } = "COM1";
    public int BaudRate { get; set; } = 9600;
    public int DataBits { get; set; } = 8;
    public System.IO.Ports.StopBits StopBits { get; set; } = System.IO.Ports.StopBits.One;
    public System.IO.Ports.Parity Parity { get; set; } = System.IO.Ports.Parity.None;
}

/// <summary>
/// Request สำหรับ Capture Raw Data
/// </summary>
public class CaptureRequest
{
    public string? Port { get; set; }
    public int? BaudRate { get; set; }
    public int DurationMs { get; set; } = 3000;
    public int MaxLines { get; set; } = 10;
}

/// <summary>
/// ผลลัพธ์จากการ Capture
/// </summary>
public class CaptureResult
{
    public bool Success { get; set; }
    public string Message { get; set; } = "";
    public List<string> CapturedLines { get; set; } = new();
    public int SampleCount { get; set; }
    public DetectedParserPattern? DetectedPattern { get; set; }
}

/// <summary>
/// Pattern ที่ตรวจพบ
/// </summary>
public class DetectedParserPattern
{
    public string Pattern { get; set; } = "";
    public int WeightGroup { get; set; }
    public int UnitGroup { get; set; }
    public string StablePattern { get; set; } = "";
    public string PatternName { get; set; } = "";
    public int MatchCount { get; set; }
    public int TotalSamples { get; set; }
    public string? SampleMatch { get; set; }
    public double? ExtractedWeight { get; set; }
    public double Confidence { get; set; }
}
