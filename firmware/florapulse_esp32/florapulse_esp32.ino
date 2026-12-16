#define MQTT_MAX_PACKET_SIZE 1024
#include <WiFi.h>
#include <PubSubClient.h>
#include <Preferences.h>

// ============================================================================
// KONFIGURASI PENGGUNA (Ubah sesuai hardware & jaringan Anda)
// ============================================================================
const char* WIFI_SSID     = "NAMA_WIFI";
const char* WIFI_PASSWORD = "PASSWORD_WIFI";

// Pengaturan MQTT Broker (harus sama dengan Advance Setting di aplikasi)
const char* MQTT_HOST     = "broker.avisha.id";
const int   MQTT_PORT     = 1883;
const char* MQTT_USER     = "FloraPulse001";
const char* MQTT_PASS     = "EFlQ0FQg85kmAG";
// Identitas alat (samakan DEVICE_ID saat setup di tab Pengaturan aplikasi)
  const char* DEVICE_ID     = "FP-Desa-01";
const char* DEVICE_NAME   = "Kotak Kebun Utama";

// Konfigurasi pin relay 4-channel: {13, 27, 26, 25} (isi -1 jika belum dipasang)
const int   VALVE_PINS[]   = {13, 27, 26};       // Relay 1 (13), Relay 2 (27), Relay 3 (26) = Baris 1, 2, 3
const int   PUMP_PIN       = 25;                 // Relay 4 (25) = Pompa utama
const int   NUM_VALVES     = sizeof(VALVE_PINS) / sizeof(VALVE_PINS[0]);
const int   LED_PIN        = 2;                  // LED bawaan ESP32 (indikator nyala)
const int   RESET_PAIR_PIN = 0;                  // Tombol BOOT ESP32 (tahan 3 dtk untuk reset pairing)

// Mayoritas modul relay memakai logika Active-LOW (ubah ke false jika Active-HIGH)
const bool  RELAY_ACTIVE_LOW = true;
// ============================================================================

// Topik MQTT (wajib diawali username broker agar cocok dengan mqtt_service.dart)
String      topicPumpCtrl;
String      topicDiscover;
String      topicStatus;
String      topicValvePrefix;
String      topicPair;

WiFiClient   espClient;
PubSubClient mqtt(espClient);
Preferences  prefs;

// ID perangkat pemilik tunggal (disimpan permanen di NVS ESP32)
String pairedOwner = "";

bool pompaNyala = false;
bool valveState[3] = {false, false, false};

unsigned long lastStatusMs        = 0;
unsigned long lastReconnectMs     = 0;
unsigned long resetBtnPressMs     = 0;
unsigned long lastOwnerActivityMs = 0;
const unsigned long STATUS_INTERVAL_MS          = 10000;
const unsigned long RECONNECT_INTERVAL_MS       = 5000;
const unsigned long RESET_HOLD_MS               = 3000;
// Auto-disconnect pairing jika tidak ada respon/aktivitas dari HP pemilik (default: 3 jam)
const unsigned long OWNER_INACTIVITY_TIMEOUT_MS = 3UL * 60UL * 60UL * 1000UL;

// Ambil nilai string JSON sederhana, contoh: {"cmd":"1","owner":"FP-APP-1234"}
String extractJsonField(const String& json, const String& key) {
  String pattern = "\"" + key + "\"";
  int keyIdx = json.indexOf(pattern);
  if (keyIdx < 0) return "";
  int colonIdx = json.indexOf(':', keyIdx + pattern.length());
  if (colonIdx < 0) return "";
  int startQuote = json.indexOf('"', colonIdx + 1);
  if (startQuote < 0) return "";
  int endQuote = json.indexOf('"', startQuote + 1);
  if (endQuote < 0) return "";
  return json.substring(startQuote + 1, endQuote);
}

bool isAuthorizedOwner(const String& owner) {
  if (pairedOwner.length() == 0) return false;
  return owner.length() > 0 && owner == pairedOwner;
}

void writeRelay(int pin, bool on) {
  if (pin < 0) return;
  const uint8_t level = RELAY_ACTIVE_LOW ? (on ? LOW : HIGH) : (on ? HIGH : LOW);
  digitalWrite(pin, level);
}

void setPompa(bool nyala) {
  pompaNyala = nyala;
  writeRelay(PUMP_PIN, nyala);
  for (int i = 0; i < NUM_VALVES && i < 3; i++) {
    valveState[i] = nyala;
    writeRelay(VALVE_PINS[i], nyala);
  }
  if (LED_PIN >= 0) {
    digitalWrite(LED_PIN, nyala ? HIGH : LOW);
  }
}

void setValve(int index, bool nyala) {
  if (index < 0 || index >= NUM_VALVES || index >= 3) return;
  valveState[index] = nyala;
  writeRelay(VALVE_PINS[index], nyala);

  // Pompa utama menyala jika minimal ada satu kran yang terbuka
  bool adaNyala = false;
  for (int i = 0; i < NUM_VALVES && i < 3; i++) {
    if (valveState[i]) {
      adaNyala = true;
      break;
    }
  }
  pompaNyala = adaNyala;
  writeRelay(PUMP_PIN, pompaNyala);
  if (LED_PIN >= 0) {
    digitalWrite(LED_PIN, pompaNyala ? HIGH : LOW);
  }
}

void kirimStatus() {
  if (!mqtt.connected()) return;

  String json = "{";
  json += "\"id\":\"" + String(DEVICE_ID) + "\",";
  json += "\"name\":\"" + String(DEVICE_NAME) + "\",";
  json += "\"online\":true,";
  json += "\"valves\":" + String(NUM_VALVES) + ",";
  json += "\"battery\":null,";
  json += "\"rssi\":" + String(WiFi.RSSI()) + ",";
  json += "\"pump\":" + String(pompaNyala ? "true" : "false") + ",";
  json += "\"owner\":" + (pairedOwner.length() > 0 ? ("\"" + pairedOwner + "\"") : "null");
  json += "}";

  mqtt.publish(topicStatus.c_str(), json.c_str());
  lastStatusMs = millis();
  Serial.println("[MQTT] Status terkirim: " + json);
}

void savePairedOwner(const String& owner) {
  pairedOwner = owner;
  prefs.putString("owner", pairedOwner);
  if (pairedOwner.length() > 0) {
    lastOwnerActivityMs = millis();
  }
}

void touchOwnerActivity() {
  lastOwnerActivityMs = millis();
}

void clearPairedOwner() {
  savePairedOwner("");
  setPompa(false);
  Serial.println("[PAIR] Owner di-set ke null. Alat siap dipasangkan ke perangkat baru.");
  kirimStatus();
  mqtt.loop();
}

void forceResetFirmware(const char* reason) {
  Serial.print("[RESET] Force reset firmware: ");
  Serial.println(reason);
  savePairedOwner("");
  setPompa(false);
  kirimStatus();
  mqtt.loop();
  delay(300);
  ESP.restart();
}

void checkOwnerInactivity() {
  if (pairedOwner.length() == 0) return;
  if (millis() - lastOwnerActivityMs >= OWNER_INACTIVITY_TIMEOUT_MS) {
    forceResetFirmware("Timeout tidak ada respon pemilik (3 jam)");
  }
}

void onMqttMessage(char* topic, byte* payload, unsigned int length) {
  String msg;
  msg.reserve(length);
  for (unsigned int i = 0; i < length; i++) {
    msg += (char)payload[i];
  }
  msg.trim();

  String t = String(topic);

  // 1. Ping discovery dari aplikasi
  if (t == topicDiscover) {
    Serial.println("[MQTT] Ping discovery diterima, mengirim status...");
    kirimStatus();
    return;
  }

  // 2. Pairing & unpairing satu perangkat: <user>/florapulse/device/<ID>/pair
  if (t == topicPair) {
    String action = extractJsonField(msg, "action");
    String owner  = extractJsonField(msg, "owner");

    if (action == "pair" && owner.length() > 0) {
      if (pairedOwner.length() == 0 || pairedOwner == owner) {
        savePairedOwner(owner);
        Serial.println("[PAIR] Terkunci ke perangkat: " + pairedOwner);
      } else {
        Serial.println("[PAIR] Ditolak! Alat sudah terkunci ke perangkat lain: " + pairedOwner);
      }
      kirimStatus();
      return;
    }

    if (action == "ping" && isAuthorizedOwner(owner)) {
      touchOwnerActivity();
      return;
    }

    if (action == "unpair") {
      if (pairedOwner.length() == 0 || pairedOwner == owner) {
        clearPairedOwner();
      } else {
        Serial.println("[PAIR] Unpair ditolak (bukan pemilik sah).");
        kirimStatus();
      }
      return;
    }
    return;
  }

  // 3. Kontrol pompa utama: wajib berasal dari pemilik sah
  if (t == topicPumpCtrl) {
    String owner = extractJsonField(msg, "owner");
    String cmd   = extractJsonField(msg, "cmd");
    if (!isAuthorizedOwner(owner)) {
      Serial.println("[MQTT] Kontrol pompa ditolak (perangkat tidak berizin / belum paired).");
      kirimStatus();
      return;
    }
    touchOwnerActivity();
    if (cmd == "1") {
      setPompa(true);
      Serial.println(">>> POMPA & SEMUA KRAN NYALA <<<");
      kirimStatus();
    } else if (cmd == "0") {
      setPompa(false);
      Serial.println(">>> POMPA & SEMUA KRAN MATI <<<");
      kirimStatus();
    } else {
      Serial.println("[MQTT] Perintah tidak dikenali: " + msg);
    }
    return;
  }

  // 4. Kontrol per kran: florapulse/device/<ID>/valve/<1..3>/kontrol (wajib pemilik sah)
  if (t.startsWith(topicValvePrefix) && t.endsWith("/kontrol")) {
    String owner = extractJsonField(msg, "owner");
    String cmd   = extractJsonField(msg, "cmd");
    if (!isAuthorizedOwner(owner)) {
      Serial.println("[MQTT] Kontrol kran ditolak (perangkat tidak berizin / belum paired).");
      kirimStatus();
      return;
    }
    touchOwnerActivity();
    int startIdx = topicValvePrefix.length();
    int endIdx = t.indexOf('/', startIdx);
    if (endIdx > startIdx) {
      int valveNum = t.substring(startIdx, endIdx).toInt();
      if (valveNum >= 1 && valveNum <= NUM_VALVES) {
        bool nyala = (cmd == "1");
        setValve(valveNum - 1, nyala);
        Serial.printf(">>> KRAN %d %s <<<\n", valveNum, nyala ? "NYALA" : "MATI");
        kirimStatus();
      }
    }
  }
}

void initHardware() {
  if (LED_PIN >= 0) {
    pinMode(LED_PIN, OUTPUT);
    digitalWrite(LED_PIN, LOW);
  }
  if (PUMP_PIN >= 0) {
    pinMode(PUMP_PIN, OUTPUT);
  }
  for (int i = 0; i < NUM_VALVES; i++) {
    if (VALVE_PINS[i] >= 0) {
      pinMode(VALVE_PINS[i], OUTPUT);
    }
  }
  if (RESET_PAIR_PIN >= 0) {
    pinMode(RESET_PAIR_PIN, INPUT_PULLUP);
  }
  setPompa(false);
}

void connectWifiBlocking() {
  WiFi.mode(WIFI_STA);
  WiFi.setAutoReconnect(true);
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);

  Serial.print("[WiFi] Menghubungkan ke ");
  Serial.println(WIFI_SSID);
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }
  Serial.println("\n[WiFi] Terhubung! IP: " + WiFi.localIP().toString());
}

void tryReconnectMqtt() {
  if (WiFi.status() != WL_CONNECTED) return;

  unsigned long now = millis();
  if (now - lastReconnectMs < RECONNECT_INTERVAL_MS) return;
  lastReconnectMs = now;

  String clientId = "ESP32-" + String(DEVICE_ID) + "-" + String(random(1000, 9999));
  String lwtPayload = "{\"id\":\"" + String(DEVICE_ID) + "\",\"online\":false}";

  Serial.print("[MQTT] Menghubungkan ke " + String(MQTT_HOST) + "... ");
  bool connected = false;
  if (strlen(MQTT_USER) > 0) {
    connected = mqtt.connect(
      clientId.c_str(),
      MQTT_USER,
      MQTT_PASS,
      topicStatus.c_str(),
      1,
      false,
      lwtPayload.c_str()
    );
  } else {
    connected = mqtt.connect(
      clientId.c_str(),
      topicStatus.c_str(),
      1,
      false,
      lwtPayload.c_str()
    );
  }

  if (connected) {
    Serial.println("Terhubung!");
    mqtt.subscribe(topicPumpCtrl.c_str(), 1);
    mqtt.subscribe(topicDiscover.c_str(), 1);
    mqtt.subscribe(topicPair.c_str(), 1);
    for (int i = 1; i <= NUM_VALVES; i++) {
      String vt = topicValvePrefix + String(i) + "/kontrol";
      mqtt.subscribe(vt.c_str(), 1);
    }
    kirimStatus();
  } else {
    Serial.printf("Gagal (rc=%d), coba lagi 5 detik...\n", mqtt.state());
  }
}

void checkManualReset() {
  // 1. Force reset via tombol BOOT (tahan 3 detik)
  if (RESET_PAIR_PIN >= 0) {
    if (digitalRead(RESET_PAIR_PIN) == LOW) {
      if (resetBtnPressMs == 0) {
        resetBtnPressMs = millis();
      } else if (millis() - resetBtnPressMs >= RESET_HOLD_MS) {
        forceResetFirmware("Tombol BOOT ditekan 3 detik");
      }
    } else {
      resetBtnPressMs = 0;
    }
  }

  // 2. Force reset via Serial Monitor: ketik RESET_PAIR
  if (Serial.available()) {
    String cmd = Serial.readStringUntil('\n');
    cmd.trim();
    if (cmd == "RESET_PAIR") {
      forceResetFirmware("Perintah Serial RESET_PAIR");
    }
  }
}

void setup() {
  Serial.begin(115200);
  randomSeed(esp_random());

  prefs.begin("florapulse", false);
  pairedOwner = prefs.getString("owner", "");
  if (pairedOwner.length() > 0) {
    lastOwnerActivityMs = millis();
    Serial.println("[PAIR] Memuat pemilik tersimpan: " + pairedOwner);
  } else {
    Serial.println("[PAIR] Belum terhubung ke perangkat manapun.");
  }

  String basePrefix = strlen(MQTT_USER) > 0
      ? (String(MQTT_USER) + "/florapulse")
      : String("florapulse");
  topicPumpCtrl    = basePrefix + "/pompa/kontrol";
  topicDiscover    = basePrefix + "/discover";
  topicStatus      = basePrefix + "/device/" + String(DEVICE_ID) + "/status";
  topicValvePrefix = basePrefix + "/device/" + String(DEVICE_ID) + "/valve/";
  topicPair        = basePrefix + "/device/" + String(DEVICE_ID) + "/pair";

  initHardware();
  connectWifiBlocking();

  mqtt.setServer(MQTT_HOST, MQTT_PORT);
  mqtt.setCallback(onMqttMessage);
  mqtt.setBufferSize(1024);
}

void loop() {
  checkManualReset();
  checkOwnerInactivity();

  if (!mqtt.connected()) {
    tryReconnectMqtt();
  } else {
    mqtt.loop();
    if (millis() - lastStatusMs >= STATUS_INTERVAL_MS) {
      kirimStatus();
    }
  }
}
