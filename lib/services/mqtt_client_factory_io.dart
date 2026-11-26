import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

/// Android/iOS/desktop: TCP ke host dan port yang dikonfigurasi.
MqttClient buatMqttClient(String host, String clientId, [int port = 1883]) =>
    MqttServerClient(host, clientId)..port = port;
