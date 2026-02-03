using System.Text.Json;
using System.Text.Json.Serialization;
using Microsoft.Extensions.Options;
using TWeight.RS232Bridge.Core.Interfaces;
using TWeight.RS232Bridge.Core.Models;

namespace TWeight.RS232Bridge.Service.Services;

/// <summary>
/// Service สำหรับจัดการ Configuration
/// </summary>
public class ConfigurationService : IConfigurationService
{
    private readonly ILogger<ConfigurationService> _logger;
    private readonly string _configPath;
    private BridgeConfiguration _currentConfig;
    private readonly object _lock = new();
    private readonly JsonSerializerOptions _jsonOptions;
    
    public event EventHandler<BridgeConfiguration>? ConfigurationChanged;

    public ConfigurationService(
        ILogger<ConfigurationService> logger,
        IOptions<BridgeConfiguration> options)
    {
        _logger = logger;
        _currentConfig = options.Value;
        _configPath = Path.Combine(AppContext.BaseDirectory, "appsettings.json");
        
        _jsonOptions = new JsonSerializerOptions
        {
            WriteIndented = true,
            PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
            PropertyNameCaseInsensitive = true,
            Converters = { new JsonStringEnumConverter() }
        };
    }

    public BridgeConfiguration GetConfiguration()
    {
        lock (_lock)
        {
            return _currentConfig;
        }
    }

    public async Task<BridgeConfiguration> LoadConfigurationAsync()
    {
        try
        {
            if (File.Exists(_configPath))
            {
                var json = await File.ReadAllTextAsync(_configPath);
                var doc = JsonDocument.Parse(json);
                
                if (doc.RootElement.TryGetProperty("Bridge", out var bridgeElement))
                {
                    var config = JsonSerializer.Deserialize<BridgeConfiguration>(
                        bridgeElement.GetRawText(),
                        _jsonOptions);
                    
                    if (config != null)
                    {
                        lock (_lock)
                        {
                            _currentConfig = config;
                        }
                        return config;
                    }
                }
            }
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error loading configuration from {Path}", _configPath);
        }
        
        return _currentConfig;
    }

    public async Task SaveConfigurationAsync(BridgeConfiguration config)
    {
        try
        {
            // Read existing file
            Dictionary<string, object> root;
            
            if (File.Exists(_configPath))
            {
                var existingJson = await File.ReadAllTextAsync(_configPath);
                root = JsonSerializer.Deserialize<Dictionary<string, object>>(existingJson) 
                    ?? new Dictionary<string, object>();
            }
            else
            {
                root = new Dictionary<string, object>();
            }
            
            // Update Bridge section
            var bridgeJson = JsonSerializer.Serialize(config, _jsonOptions);
            
            root["Bridge"] = JsonSerializer.Deserialize<JsonElement>(bridgeJson);
            
            // Write back
            var json = JsonSerializer.Serialize(root, _jsonOptions);
            
            await File.WriteAllTextAsync(_configPath, json);
            
            lock (_lock)
            {
                _currentConfig = config;
            }
            
            _logger.LogInformation("Configuration saved successfully");
            ConfigurationChanged?.Invoke(this, config);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error saving configuration to {Path}", _configPath);
            throw;
        }
    }
}
