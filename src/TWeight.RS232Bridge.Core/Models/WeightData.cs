namespace TWeight.RS232Bridge.Core.Models;

/// <summary>
/// ข้อมูลน้ำหนักจากเครื่องชั่ง
/// </summary>
public class WeightData
{
    /// <summary>
    /// น้ำหนักที่อ่านได้
    /// </summary>
    public decimal Weight { get; set; }
    
    /// <summary>
    /// หน่วยน้ำหนัก (kg, g, lb)
    /// </summary>
    public string Unit { get; set; } = "kg";
    
    /// <summary>
    /// สถานะเสถียร (น้ำหนักนิ่ง)
    /// </summary>
    public bool Stable { get; set; }
    
    /// <summary>
    /// น้ำหนักรวม (Gross)
    /// </summary>
    public decimal Gross { get; set; }
    
    /// <summary>
    /// น้ำหนักสุทธิ (Net)
    /// </summary>
    public decimal Net { get; set; }
    
    /// <summary>
    /// น้ำหนักภาชนะ (Tare)
    /// </summary>
    public decimal Tare { get; set; }
    
    /// <summary>
    /// ข้อมูลดิบจากเครื่องชั่ง
    /// </summary>
    public string? RawData { get; set; }
    
    /// <summary>
    /// เวลาที่อ่านได้
    /// </summary>
    public DateTime Timestamp { get; set; } = DateTime.UtcNow;
}

/// <summary>
/// ข้อความที่ส่งผ่าน WebSocket
/// </summary>
public class WebSocketMessage
{
    public string Type { get; set; } = "weight_update";
    public object? Data { get; set; }
    public string? Source { get; set; }
    public long Timestamp { get; set; } = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds();
}

/// <summary>
/// ข้อความ Weight Update
/// </summary>
public class WeightUpdateMessage : WebSocketMessage
{
    public WeightUpdateMessage()
    {
        Type = "weight_update";
    }
    
    public new WeightData? Data { get; set; }
}

/// <summary>
/// ข้อความ Connection Status
/// </summary>
public class ConnectionStatusMessage : WebSocketMessage
{
    public ConnectionStatusMessage()
    {
        Type = "connection_status";
    }
    
    public string Status { get; set; } = "connected";
    public string? ScaleId { get; set; }
    public string? Port { get; set; }
}

/// <summary>
/// ข้อความ Error
/// </summary>
public class ErrorMessage : WebSocketMessage
{
    public ErrorMessage()
    {
        Type = "error";
    }
    
    public string Code { get; set; } = "UNKNOWN_ERROR";
    public string Message { get; set; } = "";
}

/// <summary>
/// สถานะของ Service
/// </summary>
public class ServiceStatus
{
    public string ServiceState { get; set; } = "Stopped";
    public bool SerialConnected { get; set; }
    public string? SerialPort { get; set; }
    public int WebSocketClientCount { get; set; }
    public DateTime? LastWeightReceived { get; set; }
    public WeightData? LastWeight { get; set; }
    public DateTime StartTime { get; set; }
    public TimeSpan Uptime => DateTime.UtcNow - StartTime;
    public List<string> Errors { get; set; } = new();
}
