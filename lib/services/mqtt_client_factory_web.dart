import 'package:mqtt_client/mqtt_browser_client.dart';
import 'package:mqtt_client/mqtt_client.dart';

/// Web: browser tidak bisa TCP, pakai WebSocket aman (wss) port 8084.
MqttClient buatMqttClient(String host, String clientId, [int port = 8084]) =>
    MqttBrowserClient('wss://$host/mqtt', clientId)
      ..port = port
      ..websocketProtocols = MqttClientConstants.protocolsSingleDefault;
