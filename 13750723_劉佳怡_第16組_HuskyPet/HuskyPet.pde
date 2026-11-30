
import processing.serial.*;

// ===== Arduino 序列通訊 =====
Serial myPort;

// ===== 中文字型 =====
PFont uiFont;

// ===== 居家背景圖片 =====
PImage bgImg;

// ===== 哈士奇圖片 =====
PImage idleImg;
PImage eatImg;
PImage playImg;
PImage sleepImg;
PImage howlImg;
PImage moveImg;

// ===== 寵物狀態 =====
String currentAction = "IDLE";

// ===== 哈士奇位置 =====
float huskyX;
float huskyY;

int moveSpeed = 4;

// ===== 寵物數值 =====
int hunger = 30;
int mood = 30;
int energy = 30;

// ===== 數值時間紀錄 =====
long lastHungerTime;
long lastMoodTime;

int lastAutoSave = 0;

// ===== 數值變化時間 =====
final long HUNGER_INTERVAL = 180000;
final long MOOD_INTERVAL = 300000;

void setup() {
  size(800, 600);

  // 載入繁體中文字型
  uiFont = createFont("Microsoft JhengHei", 18, true);
  textFont(uiFont);

  // 設定哈士奇初始位置
  huskyX = width / 2;
  huskyY = 350;

  // 載入居家背景
  bgImg = loadImage("home_bg.png");

  // 載入六張哈士奇圖片
  idleImg = loadImage("idle.png");
  eatImg = loadImage("eat.png");
  playImg = loadImage("play.png");
  sleepImg = loadImage("sleep.png");
  howlImg = loadImage("howl.png");
  moveImg = loadImage("move.png");

  // 檢查圖片是否成功載入
  checkImages();

  // 讀取上次儲存的數值
  loadPetData();

  // 顯示序列埠
  println("Available ports:");
  printArray(Serial.list());

  // 連接 Maker UNO
  myPort = new Serial(this, "COM3", 9600);
  myPort.bufferUntil('\n');

  lastAutoSave = millis();
}

void draw() {

  // ===== 顯示居家背景 =====
  imageMode(CORNER);

  if (bgImg != null) {
    image(bgImg, 0, 0, width, height);
  } else {
    background(235, 239, 245);
  }

  // 確保使用中文字型
  textFont(uiFont);

  // 更新寵物數值
  updatePetStats();

  // ===== 哈士奇左右移動 =====
  if (currentAction.equals("MOVE_LEFT")) {
    huskyX -= moveSpeed;
  }

  if (currentAction.equals("MOVE_RIGHT")) {
    huskyX += moveSpeed;
  }

  // 限制哈士奇不要超出畫面
  huskyX = constrain(huskyX, 175, 625);

  // ===== 顯示三種數值 =====
  drawStatusBars();

  // ===== 選擇哈士奇圖片 =====
  imageMode(CENTER);

  PImage currentImg = idleImg;

  if (currentAction.equals("EAT")) {
    currentImg = eatImg;
  }
  else if (currentAction.equals("PLAY")) {
    currentImg = playImg;
  }
  else if (currentAction.equals("SLEEP")) {
    currentImg = sleepImg;
  }
  else if (currentAction.equals("HOWL")) {
    currentImg = howlImg;
  }
  else if (currentAction.equals("MOVE_LEFT") ||
           currentAction.equals("MOVE_RIGHT")) {
    currentImg = moveImg;
  }

  // 顯示哈士奇
  if (currentImg != null) {
    image(currentImg, huskyX, huskyY, 300, 300);
  }

  // ===== 底部資訊面板 =====
  noStroke();
  fill(255, 255, 255, 220);
  rect(140, 510, 520, 75, 18);

  // 顯示目前動作
  fill(50, 55, 70);
  textAlign(CENTER);
  textSize(20);

  text("哈士奇目前動作：" + getActionName(),
       width / 2, 540);

  // 顯示寵物提醒
  textSize(16);
  fill(80, 90, 110);

  text(getPetMessage(), width / 2, 570);

  // ===== 每分鐘自動儲存 =====
  if (millis() - lastAutoSave >= 60000) {
    savePetData();
    lastAutoSave = millis();
  }
}

// ===== 顯示三種數值 =====
void drawStatusBars() {

  textFont(uiFont);
  textAlign(LEFT);
  textSize(16);

  // 三個數值的半透明白色面板
  noStroke();
  fill(255, 255, 255, 225);

  rect(25, 35, 235, 60, 12);
  rect(280, 35, 235, 60, 12);
  rect(535, 35, 240, 60, 12);

  // 繪製數值進度條
  drawBar("飢餓值", hunger, 40, 65);
  drawBar("心情值", mood, 290, 65);
  drawBar("體力值", energy, 540, 65);
}

// ===== 繪製數值進度條 =====
void drawBar(String label, int value, float x, float y) {

  textFont(uiFont);

  fill(50);
  textAlign(LEFT);
  textSize(16);

  text(label + "  " + value + "/100", x, y);

  // 進度條背景
  noStroke();
  fill(205, 210, 220);
  rect(x, y + 10, 210, 14, 7);

  // 依照數值改變顏色
  if (value >= 60) {
    fill(70, 175, 125);
  }
  else if (value >= 30) {
    fill(235, 175, 70);
  }
  else {
    fill(220, 85, 85);
  }

  rect(x, y + 10, 210 * value / 100.0, 14, 7);
}

// ===== 接收 Arduino 指令 =====
void serialEvent(Serial port) {

  String command = port.readStringUntil('\n');

  if (command != null) {

    command = trim(command);

    println("Received: " + command);

    if (!command.equals(currentAction)) {
      changeAction(command);
    }
  }
}

// ===== 動作與數值變化 =====
void changeAction(String command) {

  currentAction = command;

  if (command.equals("EAT")) {

    hunger += 20;
    hunger = constrain(hunger, 0, 100);

    println("哈士奇正在吃飯！");
  }

  else if (command.equals("PLAY")) {

    mood += 10;
    energy -= 10;

    mood = constrain(mood, 0, 100);
    energy = constrain(energy, 0, 100);

    println("哈士奇正在玩耍！");
  }

  else if (command.equals("SLEEP")) {

    energy += 15;
    energy = constrain(energy, 0, 100);

    println("哈士奇正在睡覺！");
  }

  else if (command.equals("MOVE_LEFT") ||
           command.equals("MOVE_RIGHT")) {

    energy -= 2;
    energy = constrain(energy, 0, 100);
  }

  savePetData();
}

// ===== 數值隨時間慢慢下降 =====
void updatePetStats() {

  long now = System.currentTimeMillis();

  boolean changed = false;

  // 飢餓值每3分鐘下降1
  long hungerElapsed = now - lastHungerTime;

  if (hungerElapsed >= HUNGER_INTERVAL) {

    int decrease =
      (int)(hungerElapsed / HUNGER_INTERVAL);

    hunger = max(0, hunger - decrease);

    lastHungerTime += decrease * HUNGER_INTERVAL;

    changed = true;
  }

  // 心情值每5分鐘下降1
  long moodElapsed = now - lastMoodTime;

  if (moodElapsed >= MOOD_INTERVAL) {

    int decrease =
      (int)(moodElapsed / MOOD_INTERVAL);

    mood = max(0, mood - decrease);

    lastMoodTime += decrease * MOOD_INTERVAL;

    changed = true;
  }

  if (changed) {
    savePetData();
  }
}

// ===== 儲存寵物數值 =====
void savePetData() {

  String[] data = {
    str(hunger),
    str(mood),
    str(energy),
    str(lastHungerTime),
    str(lastMoodTime)
  };

  saveStrings("petData.txt", data);

  println("Pet data saved.");
}

// ===== 讀取寵物數值 =====
void loadPetData() {

  String[] data = loadStrings("petData.txt");

  if (data != null && data.length >= 5) {

    try {

      hunger = constrain(
        Integer.parseInt(data[0]), 0, 100);

      mood = constrain(
        Integer.parseInt(data[1]), 0, 100);

      energy = constrain(
        Integer.parseInt(data[2]), 0, 100);

      lastHungerTime = Long.parseLong(data[3]);
      lastMoodTime = Long.parseLong(data[4]);

      println("已讀取上次寵物紀錄！");

      updatePetStats();

    }
    catch (Exception e) {

      println("紀錄讀取失敗，重新設定數值。");
      resetPetData();
    }

  } else {

    println("第一次啟動哈士奇電子寵物！");
    resetPetData();
  }
}

// ===== 初始數值 =====
void resetPetData() {

  hunger = 30;
  mood = 30;
  energy = 30;

  long now = System.currentTimeMillis();

  lastHungerTime = now;
  lastMoodTime = now;

  savePetData();
}

// ===== 寵物提醒 =====
String getPetMessage() {

  if (hunger < 30) {
    return "小哈肚子餓了！記得餵牠喔！";
  }

  if (mood < 30) {
    return "小哈有點不開心，陪牠玩一下吧！";
  }

  if (energy < 30) {
    return "小哈累了，讓牠休息一下吧！";
  }

  if (currentAction.equals("EAT")) {
    return "小哈正在開心地吃飯！";
  }

  if (currentAction.equals("PLAY")) {
    return "小哈玩得很開心！";
  }

  if (currentAction.equals("SLEEP")) {
    return "小哈正在補充體力……";
  }

  return "今天也要好好照顧小哈喔！";
}

// ===== 顯示中文動作名稱 =====
String getActionName() {

  if (currentAction.equals("IDLE")) return "待機中";
  if (currentAction.equals("EAT")) return "吃飯中";
  if (currentAction.equals("PLAY")) return "玩耍中";
  if (currentAction.equals("SLEEP")) return "睡覺中";
  if (currentAction.equals("HOWL")) return "嚎叫中";
  if (currentAction.equals("MOVE_LEFT")) return "向左移動";
  if (currentAction.equals("MOVE_RIGHT")) return "向右移動";

  return currentAction;
}

// ===== 檢查圖片 =====
void checkImages() {

  if (bgImg == null) {
    println("Missing: home_bg.png");
  }

  if (idleImg == null) println("Missing: idle.png");
  if (eatImg == null) println("Missing: eat.png");
  if (playImg == null) println("Missing: play.png");
  if (sleepImg == null) println("Missing: sleep.png");
  if (howlImg == null) println("Missing: howl.png");
  if (moveImg == null) println("Missing: move.png");
}
