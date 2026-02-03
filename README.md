# TWeight RS232 Bridge

ระบบ Bridge สำหรับรับสัญญาณน้ำหนักจากเครื่องชั่งผ่าน RS232 (Serial Port) และส่งต่อผ่าน WebSocket ไปยัง Frontend Application

## 📋 สารบัญ

- [คุณสมบัติ](#คุณสมบัติ)
- [สถาปัตยกรรม](#สถาปัตยกรรม)
- [ความต้องการระบบ](#ความต้องการระบบ)
- [การติดตั้ง](#การติดตั้ง)
- [การใช้งาน](#การใช้งาน)
- [API Reference](#api-reference)
- [การตั้งค่า](#การตั้งค่า)
- [การแก้ไขปัญหา](#การแก้ไขปัญหา)

## ✨ คุณสมบัติ

- ✅ อ่านข้อมูลน้ำหนักจาก Serial Port (RS232)
- ✅ รองรับ Baud Rate หลากหลาย (9600, 19200, 38400, 115200)
- ✅ WebSocket Server สำหรับ broadcast ข้อมูลน้ำหนักแบบ Real-time
- ✅ Web UI สำหรับจัดการและดูสถานะ
- ✅ REST API สำหรับ Config และ Control
- ✅ รองรับการทำงานเป็น Windows Service
- ✅ Parser แบบ Regex สำหรับรองรับเครื่องชั่งหลายยี่ห้อ
- ✅ Auto-reconnect เมื่อ Serial Port หลุด
- ✅ Logging พร้อม File rotation

## 🏗️ สถาปัตยกรรม

```
┌─────────────────┐     ┌──────────────────────┐     ┌─────────────────┐
│   เครื่องชั่ง     │────▶│  RS232 Bridge        │────▶│  Mobile/Desktop │
│   (RS232)       │     │  (Windows Service)   │     │  App (WebSocket)│
└─────────────────┘     │                      │     └─────────────────┘
                        │  ┌────────────────┐  │
                        │  │ Serial Reader  │  │     ┌─────────────────┐
                        │  └───────┬────────┘  │────▶│  Web UI Admin   │
                        │          │           │     │  (REST API)     │
                        │  ┌───────▼────────┐  │     └─────────────────┘
                        │  │ WebSocket Srv  │  │
                        │  └────────────────┘  │
                        └──────────────────────┘
```

## 💻 ความต้องการระบบ

- **OS**: Windows 10/11 หรือ Windows Server 2016+
- **Runtime**: .NET 8.0 Runtime
- **Hardware**: USB-to-Serial Adapter หรือ Built-in COM Port

## 📥 การติดตั้ง

### 1. Build โปรเจค

```powershell
cd TWeight.RS232Bridge

# Restore dependencies
dotnet restore

# Build
dotnet build -c Release

# Publish
dotnet publish src/TWeight.RS232Bridge.Service -c Release -o ./publish
```

### 2. ทดสอบรัน

```powershell
cd publish
./TWeight.RS232Bridge.Service.exe
```

เปิด Browser ไปที่ http://localhost:5080

### 3. ติดตั้งเป็น Windows Service

```powershell
# Run as Administrator
sc create "TWeight RS232 Bridge" binPath="C:\path\to\publish\TWeight.RS232Bridge.Service.exe"
sc config "TWeight RS232 Bridge" start=auto
sc start "TWeight RS232 Bridge"
```

หรือใช้ PowerShell:

```powershell
# Run as Administrator
New-Service -Name "TWeight.RS232Bridge" `
  -BinaryPathName "C:\path\to\publish\TWeight.RS232Bridge.Service.exe" `
  -DisplayName "TWeight RS232 Bridge" `
  -StartupType Automatic `
  -Description "RS232 to WebSocket Bridge for TWeight System"

Start-Service "TWeight.RS232Bridge"
```

### 4. ตั้งค่า URL ACL (สำหรับ WebSocket)

```powershell
# Run as Administrator
netsh http add urlacl url=http://+:3002/api/ws/ user=Everyone
netsh http add urlacl url=http://+:5080/ user=Everyone
```

## 🚀 การใช้งาน

### Web UI Admin

เปิด Browser ไปที่ http://localhost:5080

- ดูน้ำหนักปัจจุบัน
- ดูสถานะการเชื่อมต่อ Serial/WebSocket
- ตั้งค่า COM Port, Baud Rate
- ตั้งค่า Parser Pattern
- Restart Service

### เชื่อมต่อ WebSocket จาก Frontend

```javascript
const ws = new WebSocket('ws://localhost:3002/api/ws');

ws.onopen = () => {
  console.log('Connected to RS232 Bridge');
};

ws.onmessage = (event) => {
  const data = JSON.parse(event.data);
  
  if (data.type === 'weight_update') {
    console.log('Weight:', data.data.weight, data.data.unit);
    console.log('Stable:', data.data.stable);
  }
};

// Heartbeat
setInterval(() => {
  if (ws.readyState === WebSocket.OPEN) {
    ws.send(JSON.stringify({ type: 'ping', timestamp: Date.now() }));
  }
}, 30000);
```

## 📡 API Reference

### Status API

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/api/status` | ดึงสถานะรวมของ Bridge |
| GET | `/api/status/weight` | ดึงน้ำหนักล่าสุด |
| GET | `/api/status/ports` | ดึงรายชื่อ COM Ports |
| GET | `/api/status/health` | Health check |

### Config API

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/api/config` | ดึงการตั้งค่าทั้งหมด |
| PUT | `/api/config` | อัพเดทการตั้งค่าทั้งหมด |
| GET | `/api/config/serial` | ดึงการตั้งค่า Serial |
| PUT | `/api/config/serial?restart=true` | อัพเดทการตั้งค่า Serial |
| GET | `/api/config/websocket` | ดึงการตั้งค่า WebSocket |
| PUT | `/api/config/websocket?restart=true` | อัพเดทการตั้งค่า WebSocket |
| GET | `/api/config/parser` | ดึงการตั้งค่า Parser |
| PUT | `/api/config/parser` | อัพเดทการตั้งค่า Parser |
| POST | `/api/config/reload` | โหลด config จากไฟล์ใหม่ |

### Service Control API

| Method | Endpoint | Description |
|--------|----------|-------------|
| POST | `/api/service/restart` | Restart Bridge |
| POST | `/api/service/serial/reconnect` | เชื่อมต่อ Serial ใหม่ |
| POST | `/api/service/serial/disconnect` | ตัดการเชื่อมต่อ Serial |
| POST | `/api/service/serial/test` | ทดสอบ Serial Port |

### WebSocket Messages

**Weight Update (Server → Client)**
```json
{
  "type": "weight_update",
  "data": {
    "weight": 123.45,
    "unit": "kg",
    "stable": true,
    "gross": 123.45,
    "net": 123.45,
    "tare": 0,
    "timestamp": "2026-01-21T10:30:00.000Z"
  },
  "source": "COM3",
  "timestamp": 1737451800000
}
```

**Connection Status (Server → Client)**
```json
{
  "type": "connection_status",
  "status": "connected",
  "source": "bridge",
  "timestamp": 1737451800000
}
```

**Ping/Pong (Heartbeat)**
```json
// Client → Server
{ "type": "ping", "timestamp": 1737451800000 }

// Server → Client
{ "type": "pong", "timestamp": 1737451800000 }
```

## ⚙️ การตั้งค่า

ไฟล์ `appsettings.json`:

```json
{
  "Bridge": {
    "Serial": {
      "Port": "COM3",
      "BaudRate": 9600,
      "DataBits": 8,
      "StopBits": "One",
      "Parity": "None",
      "Enabled": true,
      "Parser": {
        "Type": "regex",
        "Pattern": "([+-]?\\d+\\.?\\d*)\\s*(kg|g|lb)?",
        "WeightGroup": 1,
        "UnitGroup": 2,
        "StablePattern": "ST"
      }
    },
    "WebSocket": {
      "Enabled": true,
      "Port": 3002,
      "Path": "/api/ws"
    },
    "WebApi": {
      "Enabled": true,
      "Port": 5080,
      "EnableSwagger": true
    }
  }
}
```

### Parser Patterns ตัวอย่าง

| ยี่ห้อ/รูปแบบ | Pattern | ตัวอย่างข้อมูล |
|--------------|---------|---------------|
| ทั่วไป | `([+-]?\d+\.?\d*)\s*(kg\|g\|lb)?` | `123.45 kg` |
| AND/A&D | `ST,GS,([+-]?\d+\.?\d*)\s*(kg)?` | `ST,GS,+  12.345 kg` |
| Ohaus | `(\d+\.?\d*)\s*(kg\|g)` | `  123.45 g` |
| Mettler Toledo | `S\s+(\d+\.?\d*)\s*(kg)?` | `S    12.345 kg` |

## 🔧 การแก้ไขปัญหา

### Serial Port ไม่เชื่อมต่อ

1. ตรวจสอบว่า COM Port ถูกต้อง
2. ตรวจสอบ Baud Rate ตรงกับเครื่องชั่ง
3. ตรวจสอบว่าไม่มีโปรแกรมอื่นใช้ COM Port อยู่

### WebSocket ไม่ทำงาน

1. ตรวจสอบ Firewall
2. รัน URL ACL command (ดูหัวข้อติดตั้ง)
3. ตรวจสอบ Port ไม่ถูกใช้งาน

### Service ไม่ Start

1. ตรวจสอบ Event Viewer
2. ดู Log ใน folder `logs/`
3. ตรวจสอบ .NET Runtime ติดตั้งแล้ว

## 📁 โครงสร้างโปรเจค

```
TWeight.RS232Bridge/
├── TWeight.RS232Bridge.sln
├── README.md
└── src/
    ├── TWeight.RS232Bridge.Core/           # Shared Models & Interfaces
    │   ├── Models/
    │   │   ├── Configuration.cs
    │   │   └── WeightData.cs
    │   └── Interfaces/
    │       └── IServices.cs
    │
    └── TWeight.RS232Bridge.Service/        # Windows Service + Web API
        ├── Program.cs
        ├── BridgeWorker.cs
        ├── appsettings.json
        ├── Services/
        │   ├── BridgeService.cs
        │   ├── ConfigurationService.cs
        │   ├── SerialPortService.cs
        │   └── WebSocketServerService.cs
        ├── Controllers/
        │   ├── StatusController.cs
        │   ├── ConfigController.cs
        │   └── ServiceController.cs
        └── wwwroot/
            └── index.html                   # Web UI Admin
```

## 📝 License

MIT License - TWeight Team

## 🤝 Contributing

1. Fork the repository
2. Create feature branch
3. Commit changes
4. Push to branch
5. Create Pull Request
