# 🔌 TWeight RS232 Bridge - WebSocket Guide

## 📋 Overview

TWeight RS232 Bridge รองรับการเชื่อมต่อแบบ Real-time ผ่าน WebSocket เพื่อรับข้อมูลน้ำหนักจากเครื่องชั่งแบบทันที

---

## 🌐 WebSocket Endpoints

### HTTP WebSocket
```
ws://localhost:5080/ws
```
- ใช้กับการเชื่อมต่อแบบ HTTP (ไม่เข้ารหัส)
- เหมาะสำหรับการทดสอบในเครื่องเดียวกัน

### HTTPS WebSocket (Secure)
```
wss://localhost:5443/ws
```
- ใช้กับการเชื่อมต่อแบบ HTTPS (เข้ารหัส SSL/TLS)
- เหมาะสำหรับ Production และการเชื่อมต่อจากเครื่องอื่น

⚠️ **สำคัญ**: ใช้ **port 5080** สำหรับ `ws://` และ **port 5443** สำหรับ `wss://`

---

## 🧪 การทดสอบ WebSocket

### วิธีที่ 1: ใช้ไฟล์ HTML Test

1. เริ่มต้น Service:
```powershell
Set-Service TWeightRS232Bridge -StartupType Automatic
Start-Service TWeightRS232Bridge
```

2. เปิดไฟล์ test:
```powershell
start test-websocket.html
```

3. กดปุ่ม "Connect" เพื่อเชื่อมต่อ

### วิธีที่ 2: ใช้ Browser DevTools

1. เปิด Browser Console (F12)
2. รันคำสั่ง JavaScript:

```javascript
// เชื่อมต่อ HTTP WebSocket
const ws = new WebSocket('ws://localhost:5080/ws');

ws.onopen = () => {
    console.log('✅ Connected to WebSocket');
};

ws.onmessage = (event) => {
    const data = JSON.parse(event.data);
    console.log('📦 Weight data:', data);
};

ws.onerror = (error) => {
    console.error('❌ WebSocket error:', error);
};

ws.onclose = () => {
    console.log('🔌 Disconnected');
};
```

### วิธีที่ 3: ใช้ Python

```bash
pip install websocket-client
```

```python
import websocket
import json

def on_message(ws, message):
    data = json.loads(message)
    print(f"Weight: {data['weight']} {data['unit']}")
    print(f"Stable: {data['stable']}")
    print(f"Port: {data['port']}")
    print(f"Time: {data['timestamp']}")

def on_error(ws, error):
    print(f"Error: {error}")

def on_close(ws, close_status_code, close_msg):
    print("Connection closed")

def on_open(ws):
    print("Connected to WebSocket")

if __name__ == "__main__":
    ws = websocket.WebSocketApp(
        "ws://localhost:5080/ws",
        on_open=on_open,
        on_message=on_message,
        on_error=on_error,
        on_close=on_close
    )
    
    ws.run_forever()
```

---

## 📊 Message Format

### ข้อมูลที่ส่งมาจาก Server

```json
{
  "weight": 125.50,
  "unit": "kg",
  "stable": true,
  "timestamp": "2026-01-31T10:30:45.123Z",
  "port": "COM3"
}
```

### Field Descriptions

| Field | Type | Description |
|-------|------|-------------|
| `weight` | number | น้ำหนักที่อ่านได้ |
| `unit` | string | หน่วยน้ำหนัก (kg, lb, g, etc.) |
| `stable` | boolean | สถานะความเสถียรของการชั่ง |
| `timestamp` | string | เวลาที่อ่านข้อมูล (ISO 8601) |
| `port` | string | COM Port ที่อ่านข้อมูลมา |

---

## 💻 Integration Examples

### React Integration

```typescript
import { useEffect, useState } from 'react';

interface WeightData {
  weight: number;
  unit: string;
  stable: boolean;
  timestamp: string;
  port: string;
}

export function useWeightWebSocket(url: string = 'ws://localhost:5080/ws') {
  const [data, setData] = useState<WeightData | null>(null);
  const [connected, setConnected] = useState(false);

  useEffect(() => {
    const ws = new WebSocket(url);

    ws.onopen = () => {
      console.log('Connected to WebSocket');
      setConnected(true);
    };

    ws.onmessage = (event) => {
      const weightData = JSON.parse(event.data);
      setData(weightData);
    };

    ws.onerror = (error) => {
      console.error('WebSocket error:', error);
      setConnected(false);
    };

    ws.onclose = () => {
      console.log('WebSocket disconnected');
      setConnected(false);
    };

    return () => {
      ws.close();
    };
  }, [url]);

  return { data, connected };
}

// Usage in component
function WeightDisplay() {
  const { data, connected } = useWeightWebSocket();

  return (
    <div>
      <p>Status: {connected ? '✅ Connected' : '❌ Disconnected'}</p>
      {data && (
        <>
          <h2>{data.weight} {data.unit}</h2>
          <p>Stable: {data.stable ? 'Yes' : 'No'}</p>
          <p>Port: {data.port}</p>
        </>
      )}
    </div>
  );
}
```

### Node.js Integration

```javascript
const WebSocket = require('ws');

const ws = new WebSocket('ws://localhost:5080/ws');

ws.on('open', function open() {
  console.log('✅ Connected to TWeight RS232 Bridge');
});

ws.on('message', function message(data) {
  const weightData = JSON.parse(data);
  console.log('Weight:', weightData.weight, weightData.unit);
  console.log('Stable:', weightData.stable);
  console.log('Port:', weightData.port);
  console.log('---');
});

ws.on('error', function error(err) {
  console.error('❌ WebSocket error:', err);
});

ws.on('close', function close() {
  console.log('🔌 Disconnected from server');
});
```

### C# Integration

```csharp
using System;
using System.Net.WebSockets;
using System.Text;
using System.Text.Json;
using System.Threading;
using System.Threading.Tasks;

public class WeightData
{
    public double Weight { get; set; }
    public string Unit { get; set; }
    public bool Stable { get; set; }
    public DateTime Timestamp { get; set; }
    public string Port { get; set; }
}

public class WeightWebSocketClient
{
    private ClientWebSocket _ws;
    private CancellationTokenSource _cts;

    public event Action<WeightData> OnWeightReceived;
    public event Action OnConnected;
    public event Action OnDisconnected;

    public async Task ConnectAsync(string url = "ws://localhost:5080/ws")
    {
        _ws = new ClientWebSocket();
        _cts = new CancellationTokenSource();

        await _ws.ConnectAsync(new Uri(url), _cts.Token);
        OnConnected?.Invoke();

        _ = Task.Run(async () => await ReceiveLoop());
    }

    private async Task ReceiveLoop()
    {
        var buffer = new byte[4096];
        
        while (_ws.State == WebSocketState.Open)
        {
            var result = await _ws.ReceiveAsync(
                new ArraySegment<byte>(buffer), 
                _cts.Token
            );

            if (result.MessageType == WebSocketMessageType.Text)
            {
                var message = Encoding.UTF8.GetString(buffer, 0, result.Count);
                var data = JsonSerializer.Deserialize<WeightData>(message);
                OnWeightReceived?.Invoke(data);
            }
            else if (result.MessageType == WebSocketMessageType.Close)
            {
                await _ws.CloseAsync(
                    WebSocketCloseStatus.NormalClosure, 
                    "", 
                    _cts.Token
                );
                OnDisconnected?.Invoke();
            }
        }
    }

    public async Task DisconnectAsync()
    {
        if (_ws?.State == WebSocketState.Open)
        {
            await _ws.CloseAsync(
                WebSocketCloseStatus.NormalClosure, 
                "Client closing", 
                _cts.Token
            );
        }
        _cts?.Cancel();
    }
}

// Usage
class Program
{
    static async Task Main(string[] args)
    {
        var client = new WeightWebSocketClient();
        
        client.OnConnected += () => 
            Console.WriteLine("✅ Connected");
        
        client.OnWeightReceived += (data) =>
        {
            Console.WriteLine($"Weight: {data.Weight} {data.Unit}");
            Console.WriteLine($"Stable: {data.Stable}");
            Console.WriteLine($"Port: {data.Port}");
            Console.WriteLine("---");
        };
        
        client.OnDisconnected += () => 
            Console.WriteLine("🔌 Disconnected");

        await client.ConnectAsync();
        
        Console.WriteLine("Press any key to disconnect...");
        Console.ReadKey();
        
        await client.DisconnectAsync();
    }
}
```

---

## 🔧 Troubleshooting

### 1. Cannot Connect to WebSocket

**ปัญหา**: `WebSocket connection failed`

**วิธีแก้**:
```powershell
# ตรวจสอบว่า Service ทำงานอยู่
Get-Service TWeightRS232Bridge

# ถ้า Stopped ให้ Start
Start-Service TWeightRS232Bridge

# ตรวจสอบว่า API ตอบสนอง
curl http://localhost:5080/api/status
```

### 2. Connection Refused

**ปัญหา**: `Connection refused on port 5080`

**วิธีแก้**:
```powershell
# ตรวจสอบว่า port ถูกใช้งานโดย Service
netstat -ano | findstr "5080"

# ตรวจสอบ Firewall
netsh advfirewall firewall show rule name="TWeight RS232 Bridge HTTP"
netsh advfirewall firewall show rule name="TWeight RS232 Bridge HTTPS"
```

### 3. SSL Certificate Error (wss://)

**ปัญหา**: `SSL certificate validation failed`

**วิธีแก้**:
```powershell
# ตรวจสอบว่ามีไฟล์ certificate
Test-Path "C:\Program Files\TWeight\RS232Bridge\certs\server.pfx"

# ถ้าไม่มี ให้สร้างใหม่
cd "C:\Program Files\TWeight\RS232Bridge\certs"
# (ใช้คำสั่งสร้าง certificate)
```

สำหรับ Browser testing, ให้เปิด `https://localhost:5443` ก่อนแล้วยอมรับ certificate

### 4. No Data Received

**ปัญหา**: เชื่อมต่อได้แต่ไม่มีข้อมูลส่งมา

**วิธีแก้**:
```powershell
# ตรวจสอบ COM Port configuration
curl http://localhost:5080/api/ports

# ตรวจสอบ log
Get-Content "C:\Program Files\TWeight\RS232Bridge\logs\*.txt" -Tail 50
```

---

## 📈 Performance Notes

- WebSocket รองรับการเชื่อมต่อหลาย Client พร้อมกัน
- ข้อมูลจะส่งทันทีเมื่อมีการอ่านค่าจาก COM Port
- ไม่มี polling delay - Real-time data
- Automatic reconnection ควรจัดการที่ฝั่ง Client

---

## 🔒 Security Recommendations

1. **Production**: ใช้ `wss://` เท่านั้น (encrypted)
2. **Certificate**: สร้าง proper SSL certificate สำหรับ production
3. **Firewall**: จำกัดการเข้าถึงเฉพาะ IP ที่ต้องการ
4. **Authentication**: พิจารณาเพิ่ม token-based authentication

---

## 📚 Additional Resources

- [WebSocket API Documentation](https://developer.mozilla.org/en-US/docs/Web/API/WebSocket)
- [Swagger UI](http://localhost:5080/swagger) - REST API Documentation
- [Service Status](http://localhost:5080/api/status) - Check service health

---

## 🆘 Support

หากพบปัญหาในการใช้งาน:

1. ตรวจสอบ Service logs: `C:\Program Files\TWeight\RS232Bridge\logs\`
2. ตรวจสอบ Event Viewer: Windows Logs > Application
3. ทดสอบด้วย test-websocket.html ที่มาพร้อมกับ installer

---

**Version**: 1.0.5  
**Last Updated**: 2026-01-31
