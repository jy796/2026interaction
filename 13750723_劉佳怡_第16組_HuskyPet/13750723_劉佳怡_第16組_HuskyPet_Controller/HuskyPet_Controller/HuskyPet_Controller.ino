
// ===== 哈士奇電子寵物：Arduino 控制程式 =====

// 搖桿接腳
const int joyVertical = A0;
const int joyHorizontal = A1;
const int joySW = 3;

// Maker UNO 實體按鈕
const int feedButton = 2;

// 記錄上一次傳送的指令
String lastCommand = "";

void setup() {
  Serial.begin(9600);

  pinMode(joySW, INPUT_PULLUP);
  pinMode(feedButton, INPUT_PULLUP);
}

void loop() {

  // 讀取搖桿數值
  int verticalValue = analogRead(joyVertical);
  int horizontalValue = analogRead(joyHorizontal);

  // 讀取按鈕狀態
  int swValue = digitalRead(joySW);
  int feedValue = digitalRead(feedButton);

  String command = "IDLE";

  // 優先判斷餵食按鈕
  if (feedValue == LOW) {
    command = "EAT";
  }

  // 搖桿中央按壓
  else if (swValue == LOW) {
    command = "HOWL";
  }

  // 搖桿上下
  else if (verticalValue < 200) {
    command = "SLEEP";
  }
  else if (verticalValue > 800) {
    command = "PLAY";
  }

  // 搖桿左右
  else if (horizontalValue < 200) {
    command = "MOVE_LEFT";
  }
  else if (horizontalValue > 800) {
    command = "MOVE_RIGHT";
  }

  // 只有動作改變時才傳送指令
  if (command != lastCommand) {
    Serial.println(command);
    lastCommand = command;
  }

  delay(50);
}
