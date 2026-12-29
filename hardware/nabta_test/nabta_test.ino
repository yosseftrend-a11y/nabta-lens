// نبتة — جهاز التجربة: زرار واحد + مشغل صوت
// ضغطة: النبتة تتكلم. ضغطة وهي بتتكلم: تسكت.
//
// القطع: Arduino Nano أو Uno + DFPlayer Mini + زرار + سماعة 3 وات
// كارت الذاكرة: فولدر اسمه MP3 وجواه ملف 0001.mp3
//
// التوصيل:
//   الزرار   رجل -> D2     الرجل التانية -> GND
//   DFPlayer VCC -> 5V     GND -> GND
//            TX  -> D10
//            RX  -> مقاومة 1K -> D11
//            SPK_1 و SPK_2 -> السماعة
//            BUSY -> D12   (لو مش متوصل، الجهاز هيشتغل برضه)
//
// لو بدل الزرار حساس لمس TTP223: طرف الإشارة -> D2، والكود بيتعرف عليه لوحده.
// متضغطش على الزرار والجهاز لسه بيفتح (أول ثانيتين).

#include <SoftwareSerial.h>

const byte BUTTON_PIN = 2;
const byte PLAYER_RX = 10;   // يستقبل من TX بتاع المشغل
const byte PLAYER_TX = 11;   // يبعت لـ RX بتاع المشغل (عن طريق مقاومة 1K)
const byte BUSY_PIN = 12;    // LOW والصوت شغال
const byte LED = 13;

const byte VOLUME = 26;      // من 0 لـ 30
const byte TRACK = 1;        // MP3/0001.mp3
const unsigned long TRACK_MS = 70000UL;   // مدة التسجيل، بنعتمد عليها لو BUSY مش متوصل
const unsigned long SETTLE_MS = 30;       // الزرار لازم يثبت المدة دي
const unsigned long LOCK_MS = 500;        // أقل وقت بين ضغطتين

SoftwareSerial player(PLAYER_RX, PLAYER_TX);

void send(byte cmd, unsigned int arg) {
  byte f[10] = {0x7E, 0xFF, 0x06, cmd, 0x00, (byte)(arg >> 8), (byte)arg, 0, 0, 0xEF};
  unsigned int sum = 0;
  for (byte i = 1; i < 7; i++) sum += f[i];
  sum = -sum;
  f[7] = (sum >> 8) & 0xFF;
  f[8] = sum & 0xFF;
  player.write(f, 10);
  delay(30);
}

int idleLevel = HIGH;        // حالة الزرار وهو مش مضغوط
bool pressed = false;
int lastRaw = HIGH;
unsigned long rawChangedAt = 0;
unsigned long lastPress = 0;

bool playing = false;
bool busySeen = false;       // BUSY نزل LOW في التشغيلة دي؟ يبقى متوصل
unsigned long playStartedAt = 0;

void setup() {
  pinMode(BUTTON_PIN, INPUT_PULLUP);
  pinMode(BUSY_PIN, INPUT_PULLUP);
  pinMode(LED, OUTPUT);
  Serial.begin(9600);
  player.begin(9600);

  delay(2000);               // المشغل محتاج وقت يقرا الكارت
  idleLevel = digitalRead(BUTTON_PIN);
  lastRaw = idleLevel;
  send(0x06, VOLUME);
  Serial.println(idleLevel == HIGH ? F("nabta: ready (button)") : F("nabta: ready (touch sensor)"));
  for (byte i = 0; i < 3; i++) { digitalWrite(LED, HIGH); delay(120); digitalWrite(LED, LOW); delay(120); }
}

void loop() {
  unsigned long now = millis();

  int raw = digitalRead(BUTTON_PIN);
  if (raw != lastRaw) { lastRaw = raw; rawChangedAt = now; }

  if (now - rawChangedAt >= SETTLE_MS && (raw != idleLevel) != pressed) {
    pressed = !pressed;
    if (pressed && (lastPress == 0 || now - lastPress > LOCK_MS)) {
      lastPress = now;
      if (playing) {
        send(0x16, 0);       // سكوت
        playing = false;
        Serial.println(F("press: stop"));
      } else {
        send(0x12, TRACK);   // شغّل MP3/0001.mp3
        playing = true;
        busySeen = false;
        playStartedAt = now;
        Serial.println(F("press: play"));
      }
    }
  }

  // التسجيل خلص لوحده؟
  if (playing) {
    bool busy = digitalRead(BUSY_PIN) == LOW;
    unsigned long t = now - playStartedAt;
    if (busy) busySeen = true;
    if ((busySeen && !busy && t > 1500) || (!busySeen && t > TRACK_MS)) {
      playing = false;
      Serial.println(F("done"));
    }
  }

  digitalWrite(LED, playing ? HIGH : LOW);
}
