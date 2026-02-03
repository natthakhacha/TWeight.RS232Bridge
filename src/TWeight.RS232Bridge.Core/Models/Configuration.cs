using System.IO.Ports;

namespace TWeight.RS232Bridge.Core.Models;

/// <summary>
/// การตั้งค่าทั้งหมดของระบบ Bridge
/// </summary>
public class BridgeConfiguration
{
    /// <summary>
    /// การตั้งค่า Serial Port
    /// </summary>
    public SerialPortConfig Serial { get; set; } = new();
    
    /// <summary>
    /// การตั้งค่า WebSocket Server
    /// </summary>
    public WebSocketServerConfig WebSocket { get; set; } = new();
    
    /// <summary>
    /// การตั้งค่า Web API
    /// </summary>
    public WebApiConfig WebApi { get; set; } = new();
    
    /// <summary>
    /// การตั้งค่า Logging
    /// </summary>
    public LoggingConfig Logging { get; set; } = new();
    
    /// <summary>
    /// รองรับหลายเครื่องชั่ง
    /// </summary>
    public List<ScaleConfig> Scales { get; set; } = new();
}

/// <summary>
/// การตั้งค่า Serial Port
/// </summary>
public class SerialPortConfig
{
    /// <summary>
    /// ชื่อ Port (COM1, COM2, ...)
    /// </summary>
    public string Port { get; set; } = "COM1";
    
    /// <summary>
    /// Baud Rate (9600, 19200, 38400, 115200)
    /// </summary>
    public int BaudRate { get; set; } = 9600;
    
    /// <summary>
    /// Data Bits (7 หรือ 8)
    /// </summary>
    public int DataBits { get; set; } = 8;
    
    /// <summary>
    /// Stop Bits
    /// </summary>
    public StopBits StopBits { get; set; } = StopBits.One;
    
    /// <summary>
    /// Parity
    /// </summary>
    public Parity Parity { get; set; } = Parity.None;
    
    /// <summary>
    /// Read Timeout (ms)
    /// </summary>
    public int ReadTimeout { get; set; } = 1000;
    
    /// <summary>
    /// Write Timeout (ms)
    /// </summary>
    public int WriteTimeout { get; set; } = 1000;
    
    /// <summary>
    /// เปิดใช้งานหรือไม่
    /// </summary>
    public bool Enabled { get; set; } = true;
    
    /// <summary>
    /// การตั้งค่า Parser
    /// </summary>
    public WeightParserConfig Parser { get; set; } = new();
}

/// <summary>
/// การตั้งค่า Weight Parser
/// </summary>
public class WeightParserConfig
{
    /// <summary>
    /// ประเภท Parser (regex, fixed, custom)
    /// </summary>
    public string Type { get; set; } = "regex";
    
    /// <summary>
    /// Regex Pattern สำหรับอ่านน้ำหนัก
    /// </summary>
    public string Pattern { get; set; } = @"([+-]?\d+\.?\d*)\s*(kg|g|lb)?";
    
    /// <summary>
    /// Group ที่เก็บค่าน้ำหนัก
    /// </summary>
    public int WeightGroup { get; set; } = 1;
    
    /// <summary>
    /// Group ที่เก็บหน่วย
    /// </summary>
    public int UnitGroup { get; set; } = 2;
    
    /// <summary>
    /// ตัวคั่นบรรทัด
    /// </summary>
    public string LineDelimiter { get; set; } = "\r\n";
    
    /// <summary>
    /// Pattern สำหรับตรวจสอบ Stable
    /// </summary>
    public string? StablePattern { get; set; } = "ST";
}

/// <summary>
/// การตั้งค่า WebSocket Server
/// </summary>
public class WebSocketServerConfig
{
    /// <summary>
    /// เปิดใช้งานหรือไม่
    /// </summary>
    public bool Enabled { get; set; } = true;
    
    /// <summary>
    /// Port ที่ใช้
    /// </summary>
    public int Port { get; set; } = 3002;
    
    /// <summary>
    /// Path ของ WebSocket
    /// </summary>
    public string Path { get; set; } = "/api/ws";
    
    /// <summary>
    /// เปิดใช้งาน SSL หรือไม่
    /// </summary>
    public bool EnableSsl { get; set; } = false;
    
    /// <summary>
    /// Path ไปยัง Certificate
    /// </summary>
    public string? CertificatePath { get; set; }
    
    /// <summary>
    /// Password ของ Certificate
    /// </summary>
    public string? CertificatePassword { get; set; }
    
    /// <summary>
    /// Heartbeat Interval (ms)
    /// </summary>
    public int HeartbeatInterval { get; set; } = 30000;
    
    /// <summary>
    /// อนุญาต Origin ใดบ้าง (* = ทั้งหมด)
    /// </summary>
    public List<string> AllowedOrigins { get; set; } = new() { "*" };
}

/// <summary>
/// การตั้งค่า Web API สำหรับ Management
/// </summary>
public class WebApiConfig
{
    /// <summary>
    /// เปิดใช้งานหรือไม่
    /// </summary>
    public bool Enabled { get; set; } = true;
    
    /// <summary>
    /// Port ที่ใช้
    /// </summary>
    public int Port { get; set; } = 5080;
    
    /// <summary>
    /// เปิดใช้งาน SSL หรือไม่
    /// </summary>
    public bool EnableSsl { get; set; } = false;
    
    /// <summary>
    /// เปิด Swagger หรือไม่
    /// </summary>
    public bool EnableSwagger { get; set; } = true;
    
    /// <summary>
    /// API Key สำหรับ Authentication (null = ไม่ต้อง authenticate)
    /// </summary>
    public string? ApiKey { get; set; }
    
    /// <summary>
    /// อนุญาต CORS Origin ใดบ้าง
    /// </summary>
    public List<string> CorsOrigins { get; set; } = new() { "*" };
}

/// <summary>
/// การตั้งค่า Logging
/// </summary>
public class LoggingConfig
{
    /// <summary>
    /// เปิดใช้งาน File Logging หรือไม่
    /// </summary>
    public bool EnableFileLogging { get; set; } = true;
    
    /// <summary>
    /// Path สำหรับเก็บ Log
    /// </summary>
    public string LogPath { get; set; } = "logs";
    
    /// <summary>
    /// Log Level (Debug, Information, Warning, Error)
    /// </summary>
    public string LogLevel { get; set; } = "Information";
    
    /// <summary>
    /// จำนวนวันที่เก็บ Log
    /// </summary>
    public int RetainDays { get; set; } = 30;
    
    /// <summary>
    /// ขนาดไฟล์สูงสุด (MB)
    /// </summary>
    public int MaxFileSizeMB { get; set; } = 10;
}

/// <summary>
/// การตั้งค่าเครื่องชั่งแต่ละเครื่อง (สำหรับ Multi-Scale)
/// </summary>
public class ScaleConfig
{
    /// <summary>
    /// ID ของเครื่องชั่ง
    /// </summary>
    public string Id { get; set; } = "scale_1";
    
    /// <summary>
    /// ชื่อเครื่องชั่ง
    /// </summary>
    public string Name { get; set; } = "Scale 1";
    
    /// <summary>
    /// เปิดใช้งานหรือไม่
    /// </summary>
    public bool Enabled { get; set; } = true;
    
    /// <summary>
    /// การตั้งค่า Serial Port
    /// </summary>
    public SerialPortConfig Serial { get; set; } = new();
}
