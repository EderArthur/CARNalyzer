#include <BLE2902.h>
#include <BLEDevice.h>
#include <BLEServer.h>
#include <BLEUtils.h>
#include <driver/twai.h>
#include <math.h>

// Default bench mode: no vehicle or transceiver required.
// Set to 0 ONLY after configuring the physical CAN network below.
#ifndef CARNALYZER_SIMULATION
#define CARNALYZER_SIMULATION 1
#endif

// Configure these values for the ESP32 board, CAN transceiver and bus.
#define CAN_TX_GPIO GPIO_NUM_5
#define CAN_RX_GPIO GPIO_NUM_4
#define CAN_BITRATE 500000UL

/*
Velocidade da serial USB. O app descobre sozinho se é 921600 ou 115200,
mas use 921600: um carro manda centenas de frames por segundo, e 115200
não dá conta. Nas placas com USB nativo (ESP32-S3/C3 ligadas na porta
USB, e não na UART) a velocidade não faz diferença.
*/
#ifndef SERIAL_BAUD
#define SERIAL_BAUD 921600
#endif

// 1 imprime também uma linha legível de cada frame (começa com #). O app
// ignora essas linhas, mas elas dobram o volume da serial.
#ifndef CARNALYZER_SERIAL_DEBUG
#define CARNALYZER_SERIAL_DEBUG 0
#endif

static const char *DEVICE_NAME = "CARNalyzer-ESP32";
static const char *SERVICE_UUID = "6E400001-B5A3-F393-E0A9-E50E24DCCA9E";
static const char *COMMAND_UUID = "6E400002-B5A3-F393-E0A9-E50E24DCCA9E";
static const char *CAN_FRAME_UUID = "6E400003-B5A3-F393-E0A9-E50E24DCCA9E";
static const size_t BLE_CHUNK_SIZE = 20;
static const uint32_t BLE_CHUNK_DELAY_MS = 5;
static const uint32_t CAN_RX_QUEUE_LENGTH = 64;
static const uint32_t CAN_BLE_QUEUE_LENGTH = 256;
QueueHandle_t canBleQueue = nullptr;
volatile uint32_t droppedCanFrames = 0;
struct CapturedCanFrame {
  twai_message_t frame;
  uint32_t capturedAtMs;
};

BLEServer *bleServer = nullptr;
BLECharacteristic *canFrameCharacteristic = nullptr;
volatile bool deviceConnected = false;

class ServerCallbacks : public BLEServerCallbacks {
  void onConnect(BLEServer *) override {
    deviceConnected = true;
  }

  void onDisconnect(BLEServer *) override {
    deviceConnected = false;
    BLEDevice::startAdvertising();
  }
};

class CommandCallbacks : public BLECharacteristicCallbacks {
  void onWrite(BLECharacteristic *characteristic) override {
    const String command = String(characteristic->getValue().c_str());
    Serial.print("BLE command received: ");
    Serial.println(command);
  }
};

twai_timing_config_t canTimingConfig() {
#if CAN_BITRATE == 1000000UL
  return TWAI_TIMING_CONFIG_1MBITS();
#elif CAN_BITRATE == 800000UL
  return TWAI_TIMING_CONFIG_800KBITS();
#elif CAN_BITRATE == 500000UL
  return TWAI_TIMING_CONFIG_500KBITS();
#elif CAN_BITRATE == 250000UL
  return TWAI_TIMING_CONFIG_250KBITS();
#elif CAN_BITRATE == 125000UL
  return TWAI_TIMING_CONFIG_125KBITS();
#else
#error "Unsupported CAN_BITRATE. Add the matching TWAI timing configuration."
#endif
}

void startCanReceiver() {
  twai_general_config_t generalConfig =
      TWAI_GENERAL_CONFIG_DEFAULT(CAN_TX_GPIO, CAN_RX_GPIO,
                                  TWAI_MODE_LISTEN_ONLY);
  generalConfig.rx_queue_len = CAN_RX_QUEUE_LENGTH;
  const twai_timing_config_t timingConfig = canTimingConfig();
  const twai_filter_config_t filterConfig = TWAI_FILTER_CONFIG_ACCEPT_ALL();

  esp_err_t result =
      twai_driver_install(&generalConfig, &timingConfig, &filterConfig);
  if (result != ESP_OK) {
    Serial.printf("TWAI driver install failed: %s\n", esp_err_to_name(result));
    while (true) delay(1000);
  }

  result = twai_start();
  if (result != ESP_OK) {
    Serial.printf("TWAI start failed: %s\n", esp_err_to_name(result));
    while (true) delay(1000);
  }

  Serial.printf("CAN listener ready at %lu bit/s (listen-only mode)\n",
                static_cast<unsigned long>(CAN_BITRATE));
}

// Capture must not wait for BLE fragmentation or serial output.
void captureCanTask(void *) {
  CapturedCanFrame captured = {};
  while (true) {
    if (twai_receive(&captured.frame, pdMS_TO_TICKS(100)) == ESP_OK) {
      captured.capturedAtMs = millis();
      if (xQueueSend(canBleQueue, &captured, 0) != pdTRUE) droppedCanFrames++;
    }
  }
}

void startBleServer() {
  BLEDevice::init(DEVICE_NAME);
  bleServer = BLEDevice::createServer();
  bleServer->setCallbacks(new ServerCallbacks());

  BLEService *service = bleServer->createService(SERVICE_UUID);
  BLECharacteristic *commandCharacteristic = service->createCharacteristic(
      COMMAND_UUID,
      BLECharacteristic::PROPERTY_WRITE | BLECharacteristic::PROPERTY_WRITE_NR);
  commandCharacteristic->setCallbacks(new CommandCallbacks());

  canFrameCharacteristic = service->createCharacteristic(
      CAN_FRAME_UUID,
      BLECharacteristic::PROPERTY_READ | BLECharacteristic::PROPERTY_NOTIFY);
  canFrameCharacteristic->addDescriptor(new BLE2902());

  service->start();
  BLEAdvertising *advertising = BLEDevice::getAdvertising();
  advertising->addServiceUUID(SERVICE_UUID);
  advertising->setScanResponse(true);
  BLEDevice::startAdvertising();
  Serial.println("BLE ready: connect to CARNalyzer-ESP32");
}

String frameToJson(const twai_message_t &frame, uint32_t capturedAtMs) {
  String dataHex;
  if (!frame.rtr) {
    for (uint8_t index = 0; index < frame.data_length_code; index++) {
      if (frame.data[index] < 0x10) dataHex += '0';
      dataHex += String(frame.data[index], HEX);
    }
    dataHex.toUpperCase();
  }

  String payload = "{\"type\":\"can_frame\",\"timestampMs\":";
  payload += String(capturedAtMs);
  payload += ",\"id\":";
  payload += String(frame.identifier);
  payload += ",\"extended\":";
  payload += frame.extd ? "true" : "false";
  payload += ",\"rtr\":";
  payload += frame.rtr ? "true" : "false";
  payload += ",\"dlc\":";
  payload += String(frame.data_length_code);
  payload += ",\"data\":\"";
  payload += dataHex;
  payload += "\"}";
  return payload;
}

void sendFrameOverBle(const String &payload) {
  if (!deviceConnected) return;

  for (size_t offset = 0; offset < payload.length();
       offset += BLE_CHUNK_SIZE) {
    if (!deviceConnected) return;

    const size_t remaining = payload.length() - offset;
    const size_t chunkLength =
        remaining < BLE_CHUNK_SIZE ? remaining : BLE_CHUNK_SIZE;
    canFrameCharacteristic->setValue(
        reinterpret_cast<const uint8_t *>(payload.c_str() + offset),
        chunkLength);
    canFrameCharacteristic->notify();
    delay(BLE_CHUNK_DELAY_MS);
  }

  const uint8_t newline = '\n';
  canFrameCharacteristic->setValue(&newline, 1);
  canFrameCharacteristic->notify();
}

void printFrameToSerial(const twai_message_t &frame, const String &payload) {
  // Mesma linha JSON do Bluetooth: o app lê os dados pelo cabo USB.
  Serial.println(payload);
#if CARNALYZER_SERIAL_DEBUG
  Serial.printf("# CAN ID=0x%lX %s RTR=%u DLC=%u DATA=",
                static_cast<unsigned long>(frame.identifier),
                frame.extd ? "EXT" : "STD", frame.rtr ? 1 : 0,
                frame.data_length_code);
  if (frame.rtr) {
    Serial.print("<remote request>");
  } else {
    for (uint8_t index = 0; index < frame.data_length_code; index++) {
      Serial.printf("%02X", frame.data[index]);
      if (index + 1 < frame.data_length_code) Serial.print(' ');
    }
  }
  Serial.println();
#endif

  if (deviceConnected) sendFrameOverBle(payload);
}

void setup() {
  Serial.begin(SERIAL_BAUD);
#if ARDUINO_USB_CDC_ON_BOOT && ARDUINO_USB_MODE
  // USB nativo: sem cabo ligado, não espera o envio, senão a leitura do CAN trava.
  Serial.setTxTimeoutMs(0);
#endif
#if !CARNALYZER_SIMULATION
  canBleQueue = xQueueCreate(CAN_BLE_QUEUE_LENGTH, sizeof(CapturedCanFrame));
  if (canBleQueue == nullptr) {
    Serial.println("CAN queue allocation failed");
    while (true) delay(1000);
  }
  startCanReceiver();
  if (xTaskCreate(captureCanTask, "can-capture", 4096, nullptr, 2, nullptr) != pdPASS) {
    Serial.println("CAN capture task creation failed");
    while (true) delay(1000);
  }
#else
  Serial.println("SIMULATION: fictitious telemetry; CAN controller disabled");
#endif
  startBleServer();
}

void loop() {
#if CARNALYZER_SIMULATION
  static uint32_t lastSampleAt = 0;
  static uint32_t sample = 0;
  static double odometerKm = 14285.0;
  const uint32_t now = millis();
  if (now - lastSampleAt < 1000) {
    delay(5);
    return;
  }
  const double elapsedSeconds = (now - lastSampleAt) / 1000.0;
  lastSampleAt = now;
  const double phase = (sample++ % 120) / 120.0;
  const double speedKmh = 100 * pow(sin(phase * PI), 2);
  odometerKm += speedKmh * elapsedSeconds / 3600.0;
  char payload[320];
  snprintf(payload, sizeof(payload),
      "{\"type\":\"telemetry\",\"source\":\"simulation\","
      "\"timestampMs\":%lu,\"speedKmh\":%.2f,\"rpm\":%.0f,"
      "\"odometerKm\":%.4f,\"coolantTempC\":%.1f,\"batteryVoltage\":%.2f}",
      static_cast<unsigned long>(now), speedKmh, 800 + speedKmh * 32,
      odometerKm, 85 + 7 * sin(phase * PI), 14.1 + 0.15 * sin(phase * 2 * PI));
  Serial.println(payload);
  sendFrameOverBle(String(payload));
#else
  CapturedCanFrame captured = {};
  static uint32_t lastStatsAt = 0;
  if (millis() - lastStatsAt >= 5000) {
    lastStatsAt = millis();
    twai_status_info_t status = {};
    twai_get_status_info(&status);
    Serial.printf("CAN dropped (BLE queue)=%lu RX missed=%lu RX overrun=%lu\n",
        static_cast<unsigned long>(droppedCanFrames),
        static_cast<unsigned long>(status.rx_missed_count),
        static_cast<unsigned long>(status.rx_overrun_count));
  }
  if (xQueueReceive(canBleQueue, &captured, pdMS_TO_TICKS(50)) != pdTRUE) return;

  const String payload = frameToJson(captured.frame, captured.capturedAtMs);
  printFrameToSerial(captured.frame, payload);
#endif
}
