
import processing.serial.*;

// =====================================
// Arduino 序列通訊
// =====================================
Serial myPort;

// =====================================
// 中文字型
// =====================================
PFont uiFont;

// =====================================
// 原本寵物圖片
// =====================================
PImage bgImg;
PImage idleImg, eatImg, playImg;
PImage sleepImg, howlImg, moveImg;

// =====================================
// 四款小遊戲圖片
// =====================================
PImage boneGameImg;
PImage memoryGameImg;
PImage ballGameImg;
PImage mazeGameImg;

// =====================================
// 寵物狀態
// =====================================
String currentAction = "IDLE";

// 哈士奇位置
float huskyX;
float huskyY;
int moveSpeed = 4;

// =====================================
// 畫面狀態
// =====================================
final int SCREEN_HOME = 0;
final int SCREEN_GAME_MENU = 1;
final int SCREEN_GAME_PLACEHOLDER = 2;

int currentScreen = SCREEN_HOME;
String selectedGameName = "";

// =====================================
// 寵物數值
// =====================================
int hunger = 30;
int mood = 30;
int energy = 30;

// 數值時間
long lastHungerTime;
long lastMoodTime;

int lastAutoSave = 0;

final long HUNGER_INTERVAL = 180000;
final long MOOD_INTERVAL = 300000;


// =====================================
// 初始化
// =====================================

void setup() {

  size(800, 600);

  uiFont = createFont("Microsoft JhengHei", 18, true);
  textFont(uiFont);

  huskyX = width / 2;
  huskyY = 350;

  // 載入原本寵物圖片
  bgImg = loadImage("home_bg.png");

  idleImg = loadImage("idle.png");
  eatImg = loadImage("eat.png");
  playImg = loadImage("play.png");
  sleepImg = loadImage("sleep.png");
  howlImg = loadImage("howl.png");
  moveImg = loadImage("move.png");

  // 載入四款小遊戲圖片
  // 圖片放在 HuskyPet.pde 同一層資料夾
  boneGameImg = loadImage(
    sketchPath("骨頭接接樂.png")
  );

  memoryGameImg = loadImage(
    sketchPath("記憶翻牌.png")
  );

  ballGameImg = loadImage(
    sketchPath("接球遊戲.png")
  );

  mazeGameImg = loadImage(
    sketchPath("迷宮尋寶.png")
  );

  // 檢查圖片
  checkImages();

  // 讀取寵物紀錄
  loadPetData();

  // 顯示可用序列埠
  println("Available ports:");
  printArray(Serial.list());

  // 連接 Maker UNO
  myPort = new Serial(this, "COM4", 9600);
  myPort.bufferUntil('\n');

  lastAutoSave = millis();
}


// =====================================
// 主程式
// =====================================

void draw() {

  updatePetStats();

  // 每分鐘自動儲存
  if (millis() - lastAutoSave >= 60000) {

    savePetData();
    lastAutoSave = millis();
  }

  if (currentScreen == SCREEN_HOME) {

    drawHomeScreen();

  } else if (currentScreen == SCREEN_GAME_MENU) {

    drawGameCenter();

  } else if (currentScreen == SCREEN_GAME_PLACEHOLDER) {

    drawGamePlaceholder();
  }
}


// =====================================
// 寵物主畫面
// =====================================

void drawHomeScreen() {

  drawBackground();

  // 搖桿移動
  if (currentAction.equals("MOVE_LEFT")) {
    huskyX -= moveSpeed;
  }

  if (currentAction.equals("MOVE_RIGHT")) {
    huskyX += moveSpeed;
  }

  huskyX = constrain(huskyX, 175, 625);

  // 顯示寵物數值
  drawStatusBars();

  // 選擇哈士奇圖片
  imageMode(CENTER);

  PImage currentImg = idleImg;

  if (currentAction.equals("EAT")) {

    currentImg = eatImg;

  } else if (currentAction.equals("PLAY")) {

    currentImg = playImg;

  } else if (currentAction.equals("SLEEP")) {

    currentImg = sleepImg;

  } else if (currentAction.equals("HOWL")) {

    currentImg = howlImg;

  } else if (
    currentAction.equals("MOVE_LEFT") ||
    currentAction.equals("MOVE_RIGHT")
  ) {

    currentImg = moveImg;
  }

  if (currentImg != null) {

    image(currentImg, huskyX, huskyY, 300, 300);
  }

  imageMode(CORNER);

  // 底部資訊面板
  noStroke();
  fill(255, 255, 255, 220);
  rect(140, 510, 520, 75, 18);

  fill(50, 55, 70);
  textFont(uiFont);
  textAlign(CENTER);
  textSize(20);

  text(
    "哈士奇目前動作：" + getActionName(),
    width / 2,
    540
  );

  textSize(16);
  fill(80, 90, 110);

  text(
    getPetMessage(),
    width / 2,
    570
  );

  // 遊戲中心按鈕
  drawHomeGameButton();
}


// =====================================
// 主畫面遊戲中心按鈕
// =====================================

void drawHomeGameButton() {

  boolean hovered =
    mouseX >= 625 && mouseX <= 775 &&
    mouseY >= 112 && mouseY <= 157;

  noStroke();

  if (hovered) {
    fill(65, 130, 175);
  } else {
    fill(91, 151, 190);
  }

  rect(625, 112, 150, 45, 14);

  fill(255);
  textFont(uiFont);
  textAlign(CENTER, CENTER);
  textSize(17);

  text("遊戲中心", 700, 134);
}


// =====================================
// 美化版遊戲中心
// =====================================

void drawGameCenter() {

  drawBackground();

  // 主面板陰影
  noStroke();
  fill(65, 80, 100, 35);
  rect(31, 27, 750, 560, 28);

  // 主面板
  fill(255, 252, 247, 242);
  rect(25, 20, 750, 560, 28);

  // 上方裝飾
  fill(190, 220, 240);
  ellipse(85, 70, 12, 12);
  ellipse(105, 70, 8, 8);

  fill(225, 210, 185);
  ellipse(695, 70, 8, 8);
  ellipse(715, 70, 12, 12);

  // 英文小標籤
  fill(105, 155, 190);
  textFont(uiFont);
  textAlign(CENTER, CENTER);
  textSize(12);

  text(
    "HUSKY PET  MINI GAME CLUB",
    400,
    43
  );

  // 主標題
  fill(65, 85, 110);
  textSize(30);

  text(
    "哈士奇遊戲中心",
    400,
    80
  );

  // 副標題
  fill(135, 145, 155);
  textSize(15);

  text(
    "今天想和小哈玩哪一款遊戲呢？",
    400,
    111
  );

  // 四款遊戲卡片
  drawGameCard(
    "骨頭接接樂",
    "使用搖桿接住掉落的骨頭",
    boneGameImg,
    55, 140, 330, 155,
    "01"
  );

  drawGameCard(
    "記憶翻牌",
    "使用滑鼠找出相同圖案",
    memoryGameImg,
    415, 140, 330, 155,
    "02"
  );

  drawGameCard(
    "接球遊戲",
    "控制哈士奇接住飛來的球",
    ballGameImg,
    55, 320, 330, 155,
    "03"
  );

  drawGameCard(
    "迷宮尋寶",
    "控制哈士奇尋找藏起來的骨頭",
    mazeGameImg,
    415, 320, 330, 155,
    "04"
  );

  // 返回按鈕
  drawButton(
    "返回寵物主畫面",
    285, 510, 230, 45
  );
}


// =====================================
// 美化版遊戲卡片
// =====================================

void drawGameCard(
  String title,
  String description,
  PImage gameImg,
  float x,
  float y,
  float w,
  float h,
  String number
) {

  // 判斷滑鼠是否移到卡片上
  boolean hovered =
    mouseX >= x && mouseX <= x + w &&
    mouseY >= y && mouseY <= y + h;

  // 卡片陰影
  noStroke();
  fill(70, 90, 110, 25);
  rect(x + 4, y + 5, w, h, 22);

  // 卡片背景
  if (hovered) {

    fill(238, 247, 253);

  } else {

    fill(255);
  }

  rect(x, y, w, h, 22);

  // 卡片邊框
  noFill();
  stroke(225, 235, 242);
  strokeWeight(1);

  rect(x, y, w, h, 22);

  noStroke();

  // 左側插畫背景
  fill(231, 242, 250);
  rect(x + 12, y + 18, 112, 119, 16);

  // 遊戲圖片
  drawImageContain(
    gameImg,
    x + 68,
    y + 77,
    104,
    108
  );

  // 右側遊戲編號
  fill(125, 170, 200);
  textFont(uiFont);
  textAlign(LEFT, CENTER);
  textSize(11);

  text(
    "MINI GAME " + number,
    x + 140,
    y + 30
  );

  // 遊戲名稱
  fill(65, 80, 100);
  textSize(21);

  text(
    title,
    x + 140,
    y + 58
  );

  // 遊戲介紹
  fill(135, 145, 155);
  textSize(12);

  text(
    description,
    x + 140,
    y + 83
  );

  // 開始遊戲按鈕
  if (hovered) {

    fill(75, 145, 190);

  } else {

    fill(105, 165, 200);
  }

  rect(
    x + 140,
    y + 103,
    130,
    35,
    12
  );

  fill(255);
  textAlign(CENTER, CENTER);
  textSize(14);

  text(
    "開始遊戲  →",
    x + 205,
    y + 120
  );
}


// =====================================
// 圖片保持比例，不讓圖片變形
// =====================================

void drawImageContain(
  PImage img,
  float centerX,
  float centerY,
  float maxW,
  float maxH
) {

  if (img == null) {
    return;
  }

  float ratio = min(
    maxW / img.width,
    maxH / img.height
  );

  float newW = img.width * ratio;
  float newH = img.height * ratio;

  imageMode(CENTER);

  image(
    img,
    centerX,
    centerY,
    newW,
    newH
  );

  imageMode(CORNER);
}


// =====================================
// 小遊戲預留畫面
// =====================================

void drawGamePlaceholder() {

  drawBackground();

  // 面板陰影
  noStroke();
  fill(60, 80, 100, 30);
  rect(85, 80, 640, 440, 25);

  // 面板
  fill(255, 255, 255, 240);
  rect(80, 75, 640, 440, 24);

  textFont(uiFont);
  textAlign(CENTER, CENTER);

  // 遊戲名稱
  fill(70, 80, 100);
  textSize(30);

  text(
    selectedGameName,
    400,
    155
  );

  // 提示文字
  fill(110, 120, 135);
  textSize(20);

  text(
    "這款遊戲目前正在規劃中！",
    400,
    235
  );

  textSize(16);

  text(
    "之後會在這個畫面加入遊戲玩法與操作功能。",
    400,
    275
  );

  // 裝飾圖示
  fill(220, 235, 246);
  ellipse(400, 365, 100, 100);

  fill(75, 125, 165);
  textSize(38);

  text(
    "?",
    400,
    365
  );

  // 返回按鈕
  drawButton(
    "返回遊戲中心",
    285, 440, 230, 48
  );
}


// =====================================
// 共用背景
// =====================================

void drawBackground() {

  imageMode(CORNER);

  if (bgImg != null) {

    image(
      bgImg,
      0,
      0,
      width,
      height
    );

  } else {

    background(235, 239, 245);
  }
}


// =====================================
// 共用按鈕
// =====================================

void drawButton(
  String label,
  float x,
  float y,
  float w,
  float h
) {

  boolean hovered =
    mouseX >= x && mouseX <= x + w &&
    mouseY >= y && mouseY <= y + h;

  noStroke();

  if (hovered) {

    fill(65, 130, 175);

  } else {

    fill(91, 151, 190);
  }

  rect(x, y, w, h, 14);

  fill(255);
  textFont(uiFont);
  textAlign(CENTER, CENTER);
  textSize(17);

  text(
    label,
    x + w / 2,
    y + h / 2
  );
}


// =====================================
// 滑鼠操作與畫面切換
// =====================================

void mousePressed() {

  // 主畫面
  if (currentScreen == SCREEN_HOME) {

    if (
      mouseX >= 625 && mouseX <= 775 &&
      mouseY >= 112 && mouseY <= 157
    ) {

      currentScreen = SCREEN_GAME_MENU;
      currentAction = "IDLE";

      println("進入遊戲中心");
    }
  }

  // 遊戲中心
  else if (currentScreen == SCREEN_GAME_MENU) {

    // 返回主畫面
    if (
      mouseX >= 285 && mouseX <= 515 &&
      mouseY >= 510 && mouseY <= 555
    ) {

      currentScreen = SCREEN_HOME;
      currentAction = "IDLE";

      println("返回寵物主畫面");
      return;
    }

    // 骨頭接接樂
    if (
      mouseX >= 55 && mouseX <= 385 &&
      mouseY >= 140 && mouseY <= 295
    ) {

      openGamePlaceholder("骨頭接接樂");
    }

    // 記憶翻牌
    else if (
      mouseX >= 415 && mouseX <= 745 &&
      mouseY >= 140 && mouseY <= 295
    ) {

      openGamePlaceholder("記憶翻牌");
    }

    // 接球遊戲
    else if (
      mouseX >= 55 && mouseX <= 385 &&
      mouseY >= 320 && mouseY <= 475
    ) {

      openGamePlaceholder("接球遊戲");
    }

    // 迷宮尋寶
    else if (
      mouseX >= 415 && mouseX <= 745 &&
      mouseY >= 320 && mouseY <= 475
    ) {

      openGamePlaceholder("迷宮尋寶");
    }
  }

  // 小遊戲預留畫面
  else if (currentScreen == SCREEN_GAME_PLACEHOLDER) {

    if (
      mouseX >= 285 && mouseX <= 515 &&
      mouseY >= 440 && mouseY <= 488
    ) {

      currentScreen = SCREEN_GAME_MENU;

      println("返回遊戲中心");
    }
  }
}


// =====================================
// 開啟遊戲預留畫面
// =====================================

void openGamePlaceholder(String gameName) {

  selectedGameName = gameName;
  currentScreen = SCREEN_GAME_PLACEHOLDER;

  println("選擇遊戲：" + gameName);
}


// =====================================
// 寵物數值顯示
// =====================================

void drawStatusBars() {

  textFont(uiFont);
  textAlign(LEFT);
  textSize(16);

  noStroke();
  fill(255, 255, 255, 225);

  rect(25, 35, 235, 60, 12);
  rect(280, 35, 235, 60, 12);
  rect(535, 35, 240, 60, 12);

  drawBar("飢餓值", hunger, 40, 65);
  drawBar("心情值", mood, 290, 65);
  drawBar("體力值", energy, 540, 65);
}


// =====================================
// 數值進度條
// =====================================

void drawBar(
  String label,
  int value,
  float x,
  float y
) {

  textFont(uiFont);

  fill(50);
  textAlign(LEFT);
  textSize(16);

  text(
    label + "  " + value + "/100",
    x,
    y
  );

  // 進度條背景
  noStroke();
  fill(205, 210, 220);

  rect(
    x,
    y + 10,
    210,
    14,
    7
  );

  // 依照數值改變顏色
  if (value >= 60) {

    fill(70, 175, 125);

  } else if (value >= 30) {

    fill(235, 175, 70);

  } else {

    fill(220, 85, 85);
  }

  rect(
    x,
    y + 10,
    210 * value / 100.0,
    14,
    7
  );
}


// =====================================
// Arduino 序列通訊
// =====================================

void serialEvent(Serial port) {

  String command = port.readStringUntil('\n');

  if (command != null) {

    command = trim(command);

    println("Received: " + command);

    // 只有主畫面接受寵物操作
    if (
      currentScreen == SCREEN_HOME &&
      !command.equals(currentAction)
    ) {

      changeAction(command);
    }
  }
}


// =====================================
// 寵物動作與數值變化
// =====================================

void changeAction(String command) {

  currentAction = command;

  // 餵食
  if (command.equals("EAT")) {

    hunger += 20;
    hunger = constrain(hunger, 0, 100);

    println("哈士奇正在吃飯！");
  }

  // 玩耍
  else if (command.equals("PLAY")) {

    mood += 10;
    energy -= 10;

    mood = constrain(mood, 0, 100);
    energy = constrain(energy, 0, 100);

    println("哈士奇正在玩耍！");
  }

  // 睡覺
  else if (command.equals("SLEEP")) {

    energy += 15;
    energy = constrain(energy, 0, 100);

    println("哈士奇正在睡覺！");
  }

  // 移動
  else if (
    command.equals("MOVE_LEFT") ||
    command.equals("MOVE_RIGHT")
  ) {

    energy -= 2;
    energy = constrain(energy, 0, 100);
  }

  savePetData();
}


// =====================================
// 寵物數值隨時間下降
// =====================================

void updatePetStats() {

  long now = System.currentTimeMillis();

  boolean changed = false;

  long hungerElapsed = now - lastHungerTime;

  if (hungerElapsed >= HUNGER_INTERVAL) {

    int decrease =
      (int)(hungerElapsed / HUNGER_INTERVAL);

    hunger = max(0, hunger - decrease);

    lastHungerTime += decrease * HUNGER_INTERVAL;

    changed = true;
  }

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


// =====================================
// 儲存寵物數值
// =====================================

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


// =====================================
// 讀取寵物數值
// =====================================

void loadPetData() {

  String[] data = loadStrings("petData.txt");

  if (data != null && data.length >= 5) {

    try {

      hunger = constrain(
        Integer.parseInt(data[0]),
        0,
        100
      );

      mood = constrain(
        Integer.parseInt(data[1]),
        0,
        100
      );

      energy = constrain(
        Integer.parseInt(data[2]),
        0,
        100
      );

      lastHungerTime = Long.parseLong(data[3]);
      lastMoodTime = Long.parseLong(data[4]);

      println("已讀取上次寵物紀錄！");

      updatePetStats();

    } catch (Exception e) {

      println("紀錄讀取失敗，重新設定數值。");

      resetPetData();
    }

  } else {

    println("第一次啟動哈士奇電子寵物！");

    resetPetData();
  }
}


// =====================================
// 初始數值
// =====================================

void resetPetData() {

  hunger = 30;
  mood = 30;
  energy = 30;

  long now = System.currentTimeMillis();

  lastHungerTime = now;
  lastMoodTime = now;

  savePetData();
}


// =====================================
// 寵物提醒
// =====================================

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


// =====================================
// 中文動作名稱
// =====================================

String getActionName() {

  if (currentAction.equals("IDLE")) {
    return "待機中";
  }

  if (currentAction.equals("EAT")) {
    return "吃飯中";
  }

  if (currentAction.equals("PLAY")) {
    return "玩耍中";
  }

  if (currentAction.equals("SLEEP")) {
    return "睡覺中";
  }

  if (currentAction.equals("HOWL")) {
    return "嚎叫中";
  }

  if (currentAction.equals("MOVE_LEFT")) {
    return "向左移動";
  }

  if (currentAction.equals("MOVE_RIGHT")) {
    return "向右移動";
  }

  return currentAction;
}


// =====================================
// 圖片檢查
// =====================================

void checkImages() {

  // 原本寵物圖片
  if (bgImg == null) {
    println("Missing: home_bg.png");
  }

  if (idleImg == null) {
    println("Missing: idle.png");
  }

  if (eatImg == null) {
    println("Missing: eat.png");
  }

  if (playImg == null) {
    println("Missing: play.png");
  }

  if (sleepImg == null) {
    println("Missing: sleep.png");
  }

  if (howlImg == null) {
    println("Missing: howl.png");
  }

  if (moveImg == null) {
    println("Missing: move.png");
  }

  // 四款小遊戲圖片
  if (boneGameImg == null) {
    println("Missing: 骨頭接接樂.png");
  }

  if (memoryGameImg == null) {
    println("Missing: 記憶翻牌.png");
  }

  if (ballGameImg == null) {
    println("Missing: 接球遊戲.png");
  }

  if (mazeGameImg == null) {
    println("Missing: 迷宮尋寶.png");
  }
}
