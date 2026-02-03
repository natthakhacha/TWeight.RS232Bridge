using System.Net.WebSockets;
using TWeight.RS232Bridge.Core.Models;

namespace TWeight.RS232Bridge.Core.Interfaces;

/// <summary>
/// Interface สำหรับ Weight Parser
/// </summary>
public interface IWeightParser
{
    /// <summary>
    /// แปลงข้อมูลดิบจาก Serial Port เป็น WeightData
    /// </summary>
    /// <param name="rawData">ข้อมูลดิบ</param>
    /// <returns>WeightData หรือ null ถ้าแปลงไม่ได้</returns>
    WeightData? Parse(string rawData);
    
    /// <summary>
    /// ตรวจสอบว่าข้อมูลถูกต้องหรือไม่
    /// </summary>
    /// <param name="rawData">ข้อมูลดิบ</param>
    /// <returns>true ถ้าข้อมูลถูกต้อง</returns>
    bool IsValid(string rawData);
}

/// <summary>
/// Interface สำหรับ Serial Port Service
/// </summary>
public interface ISerialPortService : IDisposable
{
    /// <summary>
    /// สถานะการเชื่อมต่อ
    /// </summary>
    bool IsConnected { get; }
    
    /// <summary>
    /// ชื่อ Port ที่เชื่อมต่อ
    /// </summary>
    string? CurrentPort { get; }
    
    /// <summary>
    /// เปิดการเชื่อมต่อ
    /// </summary>
    Task<bool> ConnectAsync(SerialPortConfig config, CancellationToken cancellationToken = default);
    
    /// <summary>
    /// ปิดการเชื่อมต่อ
    /// </summary>
    Task DisconnectAsync();
    
    /// <summary>
    /// Event เมื่อได้รับข้อมูลน้ำหนัก
    /// </summary>
    event EventHandler<WeightData>? WeightReceived;
    
    /// <summary>
    /// Event เมื่อเกิด Error
    /// </summary>
    event EventHandler<string>? ErrorOccurred;
    
    /// <summary>
    /// ดึงรายชื่อ Port ที่มีในระบบ
    /// </summary>
    string[] GetAvailablePorts();
}

/// <summary>
/// Interface สำหรับ WebSocket Server Service
/// </summary>
public interface IWebSocketServerService : IDisposable
{
    /// <summary>
    /// สถานะการทำงาน
    /// </summary>
    bool IsRunning { get; }
    
    /// <summary>
    /// จำนวน Client ที่เชื่อมต่ออยู่
    /// </summary>
    int ClientCount { get; }
    
    /// <summary>
    /// เริ่มต้น Server
    /// </summary>
    Task StartAsync(WebSocketServerConfig config, CancellationToken cancellationToken = default);
    
    /// <summary>
    /// หยุด Server
    /// </summary>
    Task StopAsync();
    
    /// <summary>
    /// ส่งข้อมูลไปยัง Client ทั้งหมด
    /// </summary>
    Task BroadcastAsync<T>(T message, CancellationToken cancellationToken = default);
    
    /// <summary>
    /// Event เมื่อ Client เชื่อมต่อ
    /// </summary>
    event EventHandler<string>? ClientConnected;
    
    /// <summary>
    /// Event เมื่อ Client ตัดการเชื่อมต่อ
    /// </summary>
    event EventHandler<string>? ClientDisconnected;
}

/// <summary>
/// Interface สำหรับ Configuration Service
/// </summary>
public interface IConfigurationService
{
    /// <summary>
    /// ดึงการตั้งค่าทั้งหมด
    /// </summary>
    BridgeConfiguration GetConfiguration();
    
    /// <summary>
    /// อัพเดทการตั้งค่า
    /// </summary>
    Task SaveConfigurationAsync(BridgeConfiguration config);
    
    /// <summary>
    /// โหลดการตั้งค่าจากไฟล์
    /// </summary>
    Task<BridgeConfiguration> LoadConfigurationAsync();
    
    /// <summary>
    /// Event เมื่อการตั้งค่าเปลี่ยน
    /// </summary>
    event EventHandler<BridgeConfiguration>? ConfigurationChanged;
}

/// <summary>
/// Interface สำหรับ Bridge Service หลัก
/// </summary>
public interface IBridgeService
{
    /// <summary>
    /// สถานะของ Service
    /// </summary>
    ServiceStatus GetStatus();
    
    /// <summary>
    /// เริ่มต้น Bridge
    /// </summary>
    Task StartAsync(CancellationToken cancellationToken = default);
    
    /// <summary>
    /// หยุด Bridge
    /// </summary>
    Task StopAsync();
    
    /// <summary>
    /// Restart Bridge
    /// </summary>
    Task RestartAsync(CancellationToken cancellationToken = default);
    
    /// <summary>
    /// น้ำหนักล่าสุด
    /// </summary>
    WeightData? LastWeight { get; }
    
    /// <summary>
    /// จัดการ WebSocket connection
    /// </summary>
    Task HandleWebSocketAsync(WebSocket webSocket, CancellationToken cancellationToken = default);
}
