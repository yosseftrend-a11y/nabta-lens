// نبتة — جهاز التجربة: حساس لمس واحد + مشغل صوت
// المسة الأولى: النبتة تتكلم. المسة وهي بتتكلم: تسكت.
//
// القطع: Arduino Nano + DFPlayer Mini + حساس لمس TTP223 + سماعة 3 وات
// كارت الذاكرة: فولدر اسمه MP3 وجواه ملف 0001.mp3
//
// التوصيل:
//   TTP223  VCC -> 5V    GND -> GND    I/O -> D2
//   DFPlayer VCC -> 5V   GND -> GND
//            TX  -> D10
//            RX  -> مقاومة 1K -> D11
//            SPK_1 و SPK_2 -> السماعة
//            BUSY  -> D12   (علشان يعرف إن الصوت خلص)

#include <SoftwareSerial.h>

const byte TOUCH_PIN = 2;
const byte PLAYER_RX = 10;   // يستقبل من TX بتاع المشغل
const byte PLAYER_TX = 11;   // يبعت لـ RX بتاع المشغل (عن طريق مقاومة 1K)
const byte BUSY_PIN = 12;    // LOW وهو شغال
const byte LED = 13;

const byte VOLUME = 26;      // من 0 لـ 30
const byte TRACK = 1;        // MP3/0001.mp3
const unsigned long DEBOUNCE_MS = 600;

SoftwareSerial player(PLAYER_RX, PLAYER_TX);

void send(byte cmd, unsigned int arg) {
  byte f[10] = {0x7E, 0xFF, 0x06, cmd, 0x00, (byte)(arg >> 8), (byte)arg, 0, 0, 0xEF};
  unsigned int sum = 0;
  for (byte i = 1; i < 7; i++) sum += f[i];
  sum = -sum;
  f[7] = sum >> 8;
  f[8] = sum & 0xFF;
  player.write(f, 10);
  delay(30);
}

bool playing = false;
unsigned long playStartedAt = 0;
unsigned long lastTouch = 0;
bool lastState = LOW;

bool isBusy() {
  return digitalRead(BUSY_PIN) == LOW;
}

void setup() {
  pinMode(TOUCH_PIN, INPUT);
  pinMode(BUSY_PIN, INPUT_PULLUP);
  pinMode(LED, OUTPUT);
  Serial.begin(9600);
  player.begin(9600);

  delay(1500);               // المشغل محتاج وقت يصحى
  send(0x06, VOLUME);
  Serial.println(F("nabta: ready"));
  for (byte i = 0; i < 3; i++) { digitalWrite(LED, HIGH); delay(120); digitalWrite(LED, LOW); delay(120); }
}

void loop() {
  bool state = digitalRead(TOUCH_PIN);
  unsigned long now = millis();

  if (state == HIGH && lastState == LOW && now - lastTouch > DEBOUNCE_MS) {
    lastTouch = now;
    if (playing) {
      send(0x16, 0);           // سكوت
      playing = false;
      Serial.println(F("touch: stop"));
    } else {
      send(0x12, TRACK);       // شغّل MP3/0001.mp3
      playing = true;
      playStartedAt = now;
      Serial.println(F("touch: play"));
    }
  }
  lastState = state;

  // التسجيل خلص لوحده؟ (BUSY بيرجع HIGH)
  if (playing && now - playStartedAt > 1500 && !isBusy()) playing = false;

  digitalWrite(LED, playing ? HIGH : LOW);
}
