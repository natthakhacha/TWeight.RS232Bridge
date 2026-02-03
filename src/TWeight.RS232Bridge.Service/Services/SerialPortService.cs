using System.IO.Ports;
using System.Text;
using System.Text.RegularExpressions;
using TWeight.RS232Bridge.Core.Interfaces;
using TWeight.RS232Bridge.Core.Models;

namespace TWeight.RS232Bridge.Service.Services;

/// <summary>
/// Service สำหรับจัดการ Serial Port
/// </summary>
public class SerialPortService : ISerialPortService
{
    private readonly ILogger<SerialPortService> _logger;
    private SerialPort? _serialPort;
    private SerialPortConfig? _config;
    private CancellationTokenSource? _readCts;
    private Task? _readTask;
    private readonly StringBuilder _buffer = new();
    private bool _disposed;
    
    public bool IsConnected => _serialPort?.IsOpen ?? false;
    public string? CurrentPort => _config?.Port;
    
    public event EventHandler<WeightData>? WeightReceived;
    public event EventHandler<string>? ErrorOccurred;

    public SerialPortService(ILogger<SerialPortService> logger)
    {
        _logger = logger;
    }

    public string[] GetAvailablePorts()
    {
        try
        {
            return SerialPort.GetPortNames();
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error getting available ports");
            return Array.Empty<string>();
        }
    }

    public async Task<bool> ConnectAsync(SerialPortConfig config, CancellationToken cancellationToken = default)
    {
        try
        {
            await DisconnectAsync();
            
            _config = config;
            
            _serialPort = new SerialPort
            {
                PortName = config.Port,
                BaudRate = config.BaudRate,
                DataBits = config.DataBits,
                StopBits = config.StopBits,
                Parity = config.Parity,
                ReadTimeout = config.ReadTimeout,
                WriteTimeout = config.WriteTimeout,
                Encoding = Encoding.ASCII,
                NewLine = config.Parser.LineDelimiter
            };
            
            _serialPort.Open();
            
            _logger.LogInformation(
                "Serial port {Port} opened successfully (Baud: {BaudRate}, Data: {DataBits}, Stop: {StopBits}, Parity: {Parity})",
                config.Port, config.BaudRate, config.DataBits, config.StopBits, config.Parity);
            
            // Start reading
            _readCts = new CancellationTokenSource();
            _readTask = Task.Run(() => ReadLoopAsync(_readCts.Token), cancellationToken);
            
            return true;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error connecting to serial port {Port}", config.Port);
            ErrorOccurred?.Invoke(this, $"Connection error: {ex.Message}");
            return false;
        }
    }

    public async Task DisconnectAsync()
    {
        try
        {
            _readCts?.Cancel();
            
            if (_readTask != null)
            {
                try
                {
                    await _readTask.WaitAsync(TimeSpan.FromSeconds(2));
                }
                catch (TimeoutException)
                {
                    _logger.LogWarning("Read task did not complete in time");
                }
                catch (OperationCanceledException) { }
            }
            
            if (_serialPort?.IsOpen == true)
            {
                _serialPort.Close();
                _logger.LogInformation("Serial port {Port} closed", _config?.Port);
            }
            
            _serialPort?.Dispose();
            _serialPort = null;
            _readCts?.Dispose();
            _readCts = null;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error disconnecting serial port");
        }
    }

    private async Task ReadLoopAsync(CancellationToken cancellationToken)
    {
        _buffer.Clear();
        
        while (!cancellationToken.IsCancellationRequested && _serialPort?.IsOpen == true)
        {
            try
            {
                // Read available data
                if (_serialPort.BytesToRead > 0)
                {
                    var data = _serialPort.ReadExisting();
                    _buffer.Append(data);
                    
                    // Process complete lines
                    ProcessBuffer();
                }
                else
                {
                    await Task.Delay(50, cancellationToken);
                }
            }
            catch (OperationCanceledException)
            {
                break;
            }
            catch (IOException ex)
            {
                _logger.LogError(ex, "Serial port disconnected");
                ErrorOccurred?.Invoke(this, "Serial port disconnected");
                break;
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error reading from serial port");
                await Task.Delay(100, cancellationToken);
            }
        }
    }

    private void ProcessBuffer()
    {
        var delimiter = _config?.Parser.LineDelimiter ?? "\r\n";
        var content = _buffer.ToString();
        
        int index;
        while ((index = content.IndexOf(delimiter)) >= 0)
        {
            var line = content.Substring(0, index).Trim();
            content = content.Substring(index + delimiter.Length);
            
            if (!string.IsNullOrEmpty(line))
            {
                var weight = ParseWeight(line);
                if (weight != null)
                {
                    _logger.LogDebug("Weight received: {Weight} {Unit}", weight.Weight, weight.Unit);
                    WeightReceived?.Invoke(this, weight);
                }
            }
        }
        
        _buffer.Clear();
        _buffer.Append(content);
    }

    private WeightData? ParseWeight(string rawData)
    {
        if (_config?.Parser == null) return null;
        
        try
        {
            var pattern = _config.Parser.Pattern;
            var match = Regex.Match(rawData, pattern);
            
            if (!match.Success) return null;
            
            var weightStr = match.Groups[_config.Parser.WeightGroup].Value;
            if (!decimal.TryParse(weightStr, out var weight)) return null;
            
            var unit = "kg";
            if (_config.Parser.UnitGroup > 0 && match.Groups.Count > _config.Parser.UnitGroup)
            {
                var unitMatch = match.Groups[_config.Parser.UnitGroup].Value;
                if (!string.IsNullOrEmpty(unitMatch))
                {
                    unit = unitMatch.ToLower();
                }
            }
            
            var stable = false;
            if (!string.IsNullOrEmpty(_config.Parser.StablePattern))
            {
                stable = rawData.Contains(_config.Parser.StablePattern);
            }
            
            return new WeightData
            {
                Weight = weight,
                Unit = unit,
                Stable = stable,
                Gross = weight,
                Net = weight,
                Tare = 0,
                RawData = rawData,
                Timestamp = DateTime.UtcNow
            };
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "Error parsing weight from: {RawData}", rawData);
            return null;
        }
    }

    public void Dispose()
    {
        if (_disposed) return;
        _disposed = true;
        
        DisconnectAsync().GetAwaiter().GetResult();
        GC.SuppressFinalize(this);
    }
}
