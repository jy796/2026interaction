
import processing.serial.*;
import java.util.ArrayList;

Serial myPort;

PFont uiFont;
PFont boldFont;

PImage bgImg, idleImg, eatImg, playImg, sleepImg, howlImg, moveImg;
PImage gameCenterBgImg, boneGameImg, memoryGameImg, ballGameImg, mazeGameImg;

final float DESIGN_W = 800;
final float DESIGN_H = 600;

float uiScale, offsetX, offsetY;

String currentAction = "IDLE";

float huskyX = 400;
float huskyY = 350;
float moveSpeed = 720;

int lastFrameMillis = 0;
float deltaSeconds = 0;

int hunger = 30;
int mood = 30;
int energy = 30;

long lastHungerTime;
long lastMoodTime;

int lastAutoSave = 0;

final long HUNGER_INTERVAL = 180000;
final long MOOD_INTERVAL = 300000;

final int SCREEN_HOME = 0;
final int SCREEN_GAME_MENU = 1;
final int SCREEN_GAME_PLACEHOLDER = 2;
final int SCREEN_BONE_GAME = 3;
final int SCREEN_BONE_RESULT = 4;
final int SCREEN_MEMORY_GAME = 5;

int currentScreen = SCREEN_HOME;
String selectedGameName = "";

ArrayList<Bone> fallingBones = new ArrayList<Bone>();

float gameHuskyX = 400;
float gameHuskyY = 485;
float gameMoveSpeed = 560;

String gameMoveDirection = "IDLE";

boolean keyboardLeft = false;
boolean keyboardRight = false;

int boneScore = 0;
int boneGameDuration = 60;
int boneGameStartTime = 0;
int boneLastSpawnTime = 0;
int boneSpawnInterval = 800;

float boneBaseSpeed = 250;
float bombProbability = 0.28;

String boneGameEndReason = "TIME";
boolean boneGameFinished = false;

final int MEMORY_PAIR_COUNT = 6;
final int MEMORY_CARD_COUNT = 12;
final int MEMORY_GAME_DURATION = 30;

int[] memoryCards = new int[MEMORY_CARD_COUNT];
boolean[] memoryRevealed = new boolean[MEMORY_CARD_COUNT];
boolean[] memoryMatched = new boolean[MEMORY_CARD_COUNT];

int memoryFirstCard = -1;
int memorySecondCard = -1;
int memoryMatchedPairs = 0;
int memoryFlipCount = 0;
int memoryHideTime = 0;
int memoryGameStartTime = 0;

boolean memoryWaitingToHide = false;
boolean memoryGameWon = false;
boolean memoryGameLost = false;


// =====================================
// 初始化
// =====================================

void setup() {

  fullScreen();
  frameRate(60);

  uiFont = createFont("Microsoft JhengHei", 18, true);
  boldFont = createFont("Microsoft JhengHei Bold", 22, true);

  textFont(uiFont);

  bgImg = loadImage("home_bg.png");

  idleImg = loadImage("idle.png");
  eatImg = loadImage("eat.png");
  playImg = loadImage("play.png");
  sleepImg = loadImage("sleep.png");
  howlImg = loadImage("howl.png");
  moveImg = loadImage("move.png");

  gameCenterBgImg = loadImage("game_center_bg.png");

  boneGameImg = loadImage("骨頭接接樂.png");
  memoryGameImg = loadImage("記憶翻牌.png");
  ballGameImg = loadImage("接球遊戲.png");
  mazeGameImg = loadImage("迷宮尋寶.png");

  checkImages();
  loadPetData();

  println("Available ports:");
  printArray(Serial.list());

  myPort = new Serial(this, "COM3", 9600);
  myPort.bufferUntil('\n');

  lastAutoSave = millis();
  lastFrameMillis = millis();
}


// =====================================
// 全螢幕等比例縮放
// =====================================

void beginDesignCanvas() {

  uiScale = min(width / DESIGN_W, height / DESIGN_H);

  offsetX = (width - DESIGN_W * uiScale) / 2;
  offsetY = (height - DESIGN_H * uiScale) / 2;

  background(10, 18, 35);

  translate(offsetX, offsetY);
  scale(uiScale);
}

float logicalMouseX() {
  return (mouseX - offsetX) / uiScale;
}

float logicalMouseY() {
  return (mouseY - offsetY) / uiScale;
}


// =====================================
// 主程式
// =====================================

void draw() {

  updatePetStats();

  int nowFrameMillis = millis();

  deltaSeconds = (nowFrameMillis - lastFrameMillis) / 1000.0;
  deltaSeconds = constrain(deltaSeconds, 0, 0.05);

  lastFrameMillis = nowFrameMillis;

  if (millis() - lastAutoSave >= 60000) {
    savePetData();
    lastAutoSave = millis();
  }

  beginDesignCanvas();

  if (currentScreen == SCREEN_HOME) {
    drawHomeScreen();
  }
  else if (currentScreen == SCREEN_GAME_MENU) {
    drawGameCenter();
  }
  else if (currentScreen == SCREEN_GAME_PLACEHOLDER) {
    drawGamePlaceholder();
  }
  else if (currentScreen == SCREEN_BONE_GAME) {
    drawBoneGame();
  }
  else if (currentScreen == SCREEN_BONE_RESULT) {
    drawBoneGameResult();
  }
  else if (currentScreen == SCREEN_MEMORY_GAME) {
    drawMemoryGame();
  }
}


// =====================================
// 寵物主畫面
// =====================================

void drawHomeScreen() {

  drawBackground();

  if (currentAction.equals("MOVE_LEFT")) {
    huskyX -= moveSpeed * deltaSeconds;
  }

  if (currentAction.equals("MOVE_RIGHT")) {
    huskyX += moveSpeed * deltaSeconds;
  }

  huskyX = constrain(huskyX, 175, 625);

  drawStatusBars();

  PImage currentImg = idleImg;

  if (currentAction.equals("EAT")) currentImg = eatImg;
  else if (currentAction.equals("PLAY")) currentImg = playImg;
  else if (currentAction.equals("SLEEP")) currentImg = sleepImg;
  else if (currentAction.equals("HOWL")) currentImg = howlImg;
  else if (
    currentAction.equals("MOVE_LEFT") ||
    currentAction.equals("MOVE_RIGHT")
  ) {
    currentImg = moveImg;
  }

  imageMode(CENTER);

  if (currentImg != null) {
    image(currentImg, huskyX, huskyY, 300, 300);
  }

  imageMode(CORNER);

  noStroke();
  fill(255, 255, 255, 220);
  rect(140, 510, 520, 75, 18);

  fill(50, 55, 70);
  textFont(uiFont);
  textAlign(CENTER);
  textSize(20);

  text("哈士奇目前動作：" + getActionName(), 400, 540);

  textSize(16);
  fill(80, 90, 110);

  text(getPetMessage(), 400, 570);

  drawButton("遊戲中心", 625, 112, 150, 45);
}


// =====================================
// 遊戲中心
// =====================================

void drawGameCenter() {

  drawGameCenterBackground();
  drawSparkles();

  noStroke();
  fill(255, 245, 220, 90);
  rect(190, 78, 420, 55, 22);

  fill(255, 218, 130);
  textFont(uiFont);
  textAlign(CENTER, CENTER);
  textSize(19);

  text("✦", 215, 105);
  text("✦", 585, 105);

  fill(0);
  textFont(boldFont);
  textAlign(CENTER, CENTER);

  text("選擇遊戲，和小哈一起冒險！", 400, 105);

  textFont(uiFont);

  drawWelcomePanel();

  drawGameCard("骨頭接接樂", "搖桿控制小哈接骨頭",
    boneGameImg, 55, 210, 330, 125, 0);

  drawGameCard("記憶翻牌", "找出相同的圖案",
    memoryGameImg, 415, 210, 330, 125, 1);

  drawGameCard("接球遊戲", "控制小哈接住球",
    ballGameImg, 55, 355, 330, 125, 2);

  drawGameCard("迷宮尋寶", "探索迷宮尋找骨頭",
    mazeGameImg, 415, 355, 330, 125, 3);

  drawMagicButton("返回寵物主畫面", 285, 510, 230, 45);
}

void drawGameCenterBackground() {

  imageMode(CORNER);

  if (gameCenterBgImg != null) {
    image(gameCenterBgImg, 0, 0, 800, 600);
  }
  else {
    background(170, 200, 235);
  }
}

void drawWelcomePanel() {

  if (idleImg != null) {
    imageMode(CENTER);
    image(idleImg, 400, 175, 65, 65);
    imageMode(CORNER);
  }
}

void drawSparkles() {

  noStroke();

  for (int i = 0; i < 14; i++) {

    float x = 65 + (i * 53) % 680;
    float y = 75 + (i * 37) % 420;

    float glow = 0.5 + 0.5 * sin(frameCount * 0.045 + i);
    float s = 3 + glow * 4;

    fill(255, 224, 151, 100 + glow * 120);
    ellipse(x, y, s, s);

    if (i % 3 == 0) {
      fill(255, 255, 255, 170);
      ellipse(x, y, s * 0.45, s * 2.5);
      ellipse(x, y, s * 2.5, s * 0.45);
    }
  }
}


// =====================================
// 遊戲卡片
// =====================================

void drawGameCard(
  String title,
  String description,
  PImage gameImg,
  float x,
  float y,
  float w,
  float h,
  int theme
) {

  float mx = logicalMouseX();
  float my = logicalMouseY();

  boolean hovered =
    mx >= x && mx <= x + w &&
    my >= y && my <= y + h;

  float scaleValue = hovered ? 1.025 : 1.0;

  float cardW = w * scaleValue;
  float cardH = h * scaleValue;

  float cardX = x - (cardW - w) / 2;
  float cardY = y - (cardH - h) / 2;

  noStroke();
  fill(40, 65, 100, 45);
  rect(cardX + 4, cardY + 5, cardW, cardH, 22);

  if (theme == 0) fill(238, 222, 255, 210);
  else if (theme == 1) fill(211, 237, 255, 210);
  else if (theme == 2) fill(255, 226, 205, 210);
  else fill(218, 243, 211, 210);

  rect(cardX, cardY, cardW, cardH, 22);

  noFill();

  if (hovered) {
    stroke(255);
    strokeWeight(3);
  }
  else {
    stroke(255, 255, 255, 220);
    strokeWeight(1.5);
  }

  rect(cardX, cardY, cardW, cardH, 22);

  noStroke();
  fill(255, 255, 255, 175);
  rect(cardX + 12, cardY + 13, 112, 99, 16);

  drawImageContain(gameImg, cardX + 68, cardY + 63, 104, 88);

  fill(0);
  textFont(uiFont);
  textAlign(LEFT, CENTER);
  textSize(21);
  text(title, cardX + 140, cardY + 48);

  fill(0);
  textSize(13);
  text(description, cardX + 140, cardY + 77);

  if (hovered) fill(54, 111, 166);
  else fill(75, 133, 181);

  rect(cardX + 140, cardY + 88, 130, 29, 12);

  fill(255);
  textAlign(CENTER, CENTER);
  textSize(13);
  text("開始冒險  →", cardX + 205, cardY + 103);
}

void drawImageContain(
  PImage img,
  float centerX,
  float centerY,
  float maxW,
  float maxH
) {

  if (img == null) return;

  float ratio = min(maxW / img.width, maxH / img.height);

  float newW = img.width * ratio;
  float newH = img.height * ratio;

  imageMode(CENTER);
  image(img, centerX, centerY, newW, newH);
  imageMode(CORNER);
}


// =====================================
// 夢幻按鈕
// =====================================

void drawMagicButton(
  String label,
  float x,
  float y,
  float w,
  float h
) {

  float mx = logicalMouseX();
  float my = logicalMouseY();

  boolean hovered =
    mx >= x && mx <= x + w &&
    my >= y && my <= y + h;

  noStroke();

  if (hovered) {
    fill(255, 238, 183, 100);
    rect(x - 4, y - 4, w + 8, h + 8, 18);
    fill(72, 126, 180);
  }
  else {
    fill(94, 151, 195);
  }

  rect(x, y, w, h, 15);

  stroke(255, 255, 255, 100);
  strokeWeight(1);
  line(x + 18, y + 5, x + w - 18, y + 5);

  noStroke();
  fill(255);

  textFont(uiFont);
  textAlign(CENTER, CENTER);
  textSize(15);

  text(label, x + w / 2, y + h / 2);
}


// =====================================
// 遊戲預留畫面
// =====================================

void drawGamePlaceholder() {

  drawGameCenterBackground();
  drawSparkles();

  noStroke();
  fill(255, 255, 255, 215);
  rect(80, 75, 640, 440, 25);

  textFont(uiFont);
  textAlign(CENTER, CENTER);

  fill(0);
  textSize(30);
  text(selectedGameName, 400, 155);

  textSize(20);
  text("這款遊戲目前正在規劃中！", 400, 235);

  textSize(16);
  text("之後會在這個畫面加入遊戲玩法與操作功能。", 400, 275);

  fill(222, 235, 250);
  ellipse(400, 365, 100, 100);

  fill(255, 196, 103);
  textSize(40);
  text("★", 400, 365);

  drawMagicButton("返回遊戲中心", 285, 440, 230, 48);
}


// =====================================
// 客廳背景
// =====================================

void drawBackground() {

  imageMode(CORNER);

  if (bgImg != null) {
    image(bgImg, 0, 0, DESIGN_W, DESIGN_H);
  }
  else {
    background(235, 239, 245);
  }
}


// =====================================
// 遊戲中心按鈕
// =====================================

void drawButton(
  String label,
  float x,
  float y,
  float w,
  float h
) {

  float mx = logicalMouseX();
  float my = logicalMouseY();

  boolean hovered =
    mx >= x && mx <= x + w &&
    my >= y && my <= y + h;

  noStroke();
  fill(20, 55, 100, 75);
  rect(x + 2, y + 4, w, h, 16);

  if (hovered) fill(42, 105, 165);
  else fill(55, 125, 185);

  rect(x, y, w, h, 16);

  noFill();
  stroke(255, 255, 255, 230);
  strokeWeight(2);
  rect(x, y, w, h, 16);

  noStroke();
  fill(255);

  textFont(boldFont);
  textAlign(CENTER, CENTER);
  textSize(19);

  text(label, x + w / 2 + 9, y + h / 2);

  if (idleImg != null) {
    imageMode(CENTER);
    image(idleImg, x + 22, y - 3, 48, 48);
    imageMode(CORNER);
  }

  textFont(uiFont);
}


// =====================================
// 骨頭接接樂：開始遊戲
// =====================================

void startBoneGame() {

  currentScreen = SCREEN_BONE_GAME;

  fallingBones.clear();

  boneScore = 0;
  boneGameEndReason = "TIME";

  gameHuskyX = 400;
  gameHuskyY = 485;

  gameMoveDirection = "IDLE";

  keyboardLeft = false;
  keyboardRight = false;

  boneGameStartTime = millis();
  boneLastSpawnTime = millis();

  boneBaseSpeed = 250;
  boneSpawnInterval = 800;

  boneGameFinished = false;

  lastFrameMillis = millis();

  println("骨頭接接樂開始！");
}


// =====================================
// 骨頭接接樂：遊戲畫面
// =====================================

void drawBoneGame() {

  drawGameCenterBackground();

  noStroke();
  fill(15, 35, 75, 135);
  rect(35, 75, 730, 475, 24);

  fill(255, 255, 255, 30);
  rect(45, 85, 710, 455, 20);

  textFont(boldFont);
  textAlign(CENTER, CENTER);
  fill(255);
  textSize(27);
  text("骨頭接接樂", 400, 42);

  int elapsedSeconds =
    (millis() - boneGameStartTime) / 1000;

  int remainingTime =
    max(0, boneGameDuration - elapsedSeconds);

  fill(255, 255, 255, 225);

  rect(55, 90, 180, 48, 14);
  rect(310, 90, 180, 48, 14);
  rect(565, 90, 180, 48, 14);

  textFont(uiFont);
  textSize(18);
  fill(35, 55, 85);
  textAlign(CENTER, CENTER);

  text("骨頭：" + boneScore, 145, 114);
  text("剩餘時間：" + remainingTime, 400, 114);

  fill(190, 55, 55);
  text("小心炸彈！", 655, 114);

  textSize(13);
  fill(255);

  text(
    "接住骨頭加分！碰到炸彈就會立刻結束遊戲！",
    400,
    158
  );

  if (millis() - boneLastSpawnTime >= boneSpawnInterval) {
    spawnBone();
    boneLastSpawnTime = millis();
  }

  updateGameHusky();
  updateAndDrawBones();
  drawGameHusky();

  noStroke();
  fill(65, 119, 173, 235);
  rect(675, 18, 105, 40, 12);

  fill(255);
  textSize(14);
  text("返回選單", 727, 38);

  if (
    currentScreen == SCREEN_BONE_GAME &&
    remainingTime <= 0
  ) {
    boneGameEndReason = "TIME";
    finishBoneGame();
  }
}


// =====================================
// 產生骨頭或炸彈
// =====================================

void spawnBone() {

  float itemX = random(85, 715);
  float itemY = 175;

  float speed = boneBaseSpeed + boneScore * 7;
  speed = min(speed, 560);

  boolean isBomb = random(1) < bombProbability;

  fallingBones.add(
    new Bone(itemX, itemY, speed, isBomb)
  );

  boneSpawnInterval = max(320, 800 - boneScore * 12);
}


// =====================================
// 更新小哈移動
// =====================================

void updateGameHusky() {

  float direction = 0;

  if (gameMoveDirection.equals("MOVE_LEFT")) {
    direction = -1;
  }
  else if (gameMoveDirection.equals("MOVE_RIGHT")) {
    direction = 1;
  }

  if (keyboardLeft) direction = -1;
  if (keyboardRight) direction = 1;

  gameHuskyX += direction * gameMoveSpeed * deltaSeconds;

  gameHuskyX = constrain(gameHuskyX, 100, 700);
}


// =====================================
// 更新掉落物與碰撞判定
// =====================================

void updateAndDrawBones() {

  for (int i = fallingBones.size() - 1; i >= 0; i--) {

    Bone b = fallingBones.get(i);

    b.y += b.speed * deltaSeconds;

    if (b.isBomb) {
      drawBomb(b.x, b.y, 1.0);
    }
    else {
      drawBone(b.x, b.y, 1.0);
    }

    boolean touchedHusky =
      b.y >= gameHuskyY - 48 &&
      b.y <= gameHuskyY + 35 &&
      abs(b.x - gameHuskyX) < 68;

    if (touchedHusky) {

      if (b.isBomb) {

        boneGameEndReason = "BOMB";
        fallingBones.remove(i);
        finishBoneGame();
        return;
      }
      else {

        boneScore++;

        boneBaseSpeed = min(420, 250 + boneScore * 5);

        fallingBones.remove(i);
        continue;
      }
    }

    if (b.y > 555) {
      fallingBones.remove(i);
    }
  }
}


// =====================================
// 繪製炸彈
// =====================================

void drawBomb(float x, float y, float s) {

  pushMatrix();

  translate(x, y);
  scale(s);

  noStroke();
  fill(25, 27, 38);
  ellipse(0, 5, 34, 34);

  fill(90, 95, 110);
  ellipse(-7, -2, 9, 9);

  stroke(100, 65, 40);
  strokeWeight(5);
  line(5, -10, 12, -19);

  stroke(255, 165, 40);
  strokeWeight(4);
  line(12, -19, 17, -25);

  noStroke();
  fill(255, 190, 45);
  ellipse(19, -27, 8, 8);

  fill(255, 90, 35);
  ellipse(19, -27, 4, 4);

  fill(255);
  ellipse(-6, 7, 5, 5);
  ellipse(6, 7, 5, 5);

  stroke(255);
  strokeWeight(2);
  line(-5, 16, 5, 16);

  popMatrix();
}


// =====================================
// 繪製骨頭
// =====================================

void drawBone(float x, float y, float s) {

  pushMatrix();

  translate(x, y);
  rotate(-0.55);
  scale(s);

  noStroke();
  fill(255, 244, 215);

  rect(-19, -7, 38, 14, 7);

  ellipse(-19, -9, 15, 15);
  ellipse(-19, 9, 15, 15);
  ellipse(19, -9, 15, 15);
  ellipse(19, 9, 15, 15);

  noFill();
  stroke(220, 190, 130);
  strokeWeight(1.2);

  rect(-19, -7, 38, 14, 7);

  popMatrix();
}


// =====================================
// 繪製遊戲中的小哈
// =====================================

void drawGameHusky() {

  PImage dogImg = moveImg;

  if (dogImg == null) dogImg = idleImg;

  if (dogImg != null) {

    imageMode(CENTER);
    image(dogImg, gameHuskyX, gameHuskyY, 125, 125);
    imageMode(CORNER);
  }
  else {

    noStroke();
    fill(230);
    ellipse(gameHuskyX, gameHuskyY, 85, 85);
  }
}


// =====================================
// 結束遊戲
// =====================================

void finishBoneGame() {

  if (boneGameFinished) return;

  boneGameFinished = true;

  currentScreen = SCREEN_BONE_RESULT;

  gameMoveDirection = "IDLE";

  keyboardLeft = false;
  keyboardRight = false;

  println("骨頭接接樂結束，分數：" + boneScore);

  if (boneGameEndReason.equals("BOMB")) {
    println("小哈碰到炸彈，遊戲結束！");
  }
  else {
    println("時間到，遊戲結束！");
  }
}


// =====================================
// 遊戲結果畫面
// =====================================

void drawBoneGameResult() {

  drawGameCenterBackground();
  drawSparkles();

  noStroke();
  fill(255, 255, 255, 235);

  rect(120, 75, 560, 440, 28);

  textFont(boldFont);
  textAlign(CENTER, CENTER);

  if (boneGameEndReason.equals("BOMB")) {

    fill(190, 55, 55);
    textSize(30);
    text("BOOM！小哈被炸到了！", 400, 125);

    textFont(uiFont);
    textSize(16);
    fill(75, 75, 85);

    text("嗚嗚……下次要小心躲開炸彈喔！", 400, 165);

    drawCryingHusky(400, 255, 0.62);
  }
  else {

    fill(40, 95, 145);
    textSize(34);
    text("時間到！", 400, 145);

    textFont(uiFont);
    textSize(18);
    fill(75, 85, 100);

    text("成功撐過 60 秒！", 400, 195);
  }

  textFont(uiFont);
  textSize(20);
  fill(65, 95, 130);

  text("小哈這次接到了", 400, 320);

  textFont(boldFont);
  textSize(48);
  fill(225, 153, 65);

  text(str(boneScore), 400, 375);

  textFont(uiFont);
  textSize(18);
  fill(65, 95, 130);

  text("根骨頭！", 400, 408);

  noStroke();
  fill(75, 133, 181);
  rect(205, 455, 185, 45, 16);

  fill(255);
  textSize(16);
  text("再玩一次", 297, 478);

  fill(110, 145, 175);
  rect(410, 455, 185, 45, 16);

  fill(255);
  text("返回遊戲中心", 502, 478);
}


// =====================================
// 可愛版哭哭臉小哈
// =====================================

void drawCryingHusky(float x, float y, float s) {

  pushMatrix();

  translate(x, y);
  scale(s);

  noStroke();
  fill(120, 130, 145);

  triangle(-43, -28, -37, -67, -10, -43);
  triangle(43, -28, 37, -67, 10, -43);

  fill(245, 175, 185);

  triangle(-37, -39, -35, -59, -22, -42);
  triangle(37, -39, 35, -59, 22, -42);

  fill(155, 164, 178);
  ellipse(0, 0, 105, 100);

  fill(250, 248, 238);
  ellipse(0, 13, 80, 69);

  ellipse(0, -23, 39, 43);

  fill(75, 155, 215);
  ellipse(-22, -5, 13, 16);
  ellipse(22, -5, 13, 16);

  fill(255);
  ellipse(-25, -9, 4, 4);
  ellipse(19, -9, 4, 4);

  noFill();
  stroke(85, 90, 105);
  strokeWeight(2.5);

  arc(-22, -17, 17, 10, PI + 0.2, TWO_PI - 0.1);
  arc(22, -17, 17, 10, PI + 0.1, TWO_PI - 0.2);

  noStroke();
  fill(100, 190, 245);

  ellipse(-29, 13, 7, 11);
  ellipse(29, 13, 7, 11);

  triangle(-32, 15, -26, 15, -29, 24);
  triangle(26, 15, 32, 15, 29, 24);

  fill(65, 65, 75);
  ellipse(0, 23, 10, 8);

  noFill();
  stroke(100, 80, 85);
  strokeWeight(2.5);

  arc(0, 38, 18, 13, PI + 0.1, TWO_PI - 0.1);

  noStroke();
  fill(245, 170, 180, 150);

  ellipse(-35, 25, 13, 8);
  ellipse(35, 25, 13, 8);

  fill(100, 175, 225);
  textFont(uiFont);
  textAlign(CENTER, CENTER);
  textSize(15);
  text("……", 0, -77);

  popMatrix();
}


// =====================================
// 鍵盤測試控制
// =====================================

void keyPressed() {

  if (currentScreen == SCREEN_BONE_GAME) {

    if (keyCode == LEFT || key == 'a' || key == 'A') {
      keyboardLeft = true;
    }

    if (keyCode == RIGHT || key == 'd' || key == 'D') {
      keyboardRight = true;
    }
  }
}

void keyReleased() {

  if (currentScreen == SCREEN_BONE_GAME) {

    if (keyCode == LEFT || key == 'a' || key == 'A') {
      keyboardLeft = false;
    }

    if (keyCode == RIGHT || key == 'd' || key == 'D') {
      keyboardRight = false;
    }
  }
}


// =====================================
// 骨頭與炸彈資料類別
// =====================================

class Bone {

  float x;
  float y;
  float speed;

  boolean isBomb;

  Bone(float startX, float startY, float fallSpeed, boolean bomb) {

    x = startX;
    y = startY;
    speed = fallSpeed;
    isBomb = bomb;
  }
}


// =====================================
// 滑鼠操作
// =====================================

void mousePressed() {

  float mx = logicalMouseX();
  float my = logicalMouseY();

  if (currentScreen == SCREEN_HOME) {

    if (
      mx >= 625 && mx <= 775 &&
      my >= 112 && my <= 157
    ) {
      currentScreen = SCREEN_GAME_MENU;
      currentAction = "IDLE";
    }
  }

  else if (currentScreen == SCREEN_GAME_MENU) {

    if (
      mx >= 285 && mx <= 515 &&
      my >= 510 && my <= 555
    ) {
      currentScreen = SCREEN_HOME;
      currentAction = "IDLE";
      return;
    }

    if (
      mx >= 55 && mx <= 385 &&
      my >= 210 && my <= 335
    ) {
      startBoneGame();
    }

    else if (
      mx >= 415 && mx <= 745 &&
      my >= 210 && my <= 335
    ) {
      startMemoryGame();
    }

    else if (
      mx >= 55 && mx <= 385 &&
      my >= 355 && my <= 480
    ) {
      openGamePlaceholder("接球遊戲");
    }

    else if (
      mx >= 415 && mx <= 745 &&
      my >= 355 && my <= 480
    ) {
      openGamePlaceholder("迷宮尋寶");
    }
  }

  else if (currentScreen == SCREEN_MEMORY_GAME) {

    handleMemoryGameClick(mx, my);
  }

  else if (currentScreen == SCREEN_GAME_PLACEHOLDER) {

    if (
      mx >= 285 && mx <= 515 &&
      my >= 440 && my <= 488
    ) {
      currentScreen = SCREEN_GAME_MENU;
    }
  }

  else if (currentScreen == SCREEN_BONE_GAME) {

    if (
      mx >= 675 && mx <= 780 &&
      my >= 18 && my <= 58
    ) {
      currentScreen = SCREEN_GAME_MENU;

      gameMoveDirection = "IDLE";

      keyboardLeft = false;
      keyboardRight = false;
    }
  }

  else if (currentScreen == SCREEN_BONE_RESULT) {

    if (
      mx >= 205 && mx <= 390 &&
      my >= 455 && my <= 500
    ) {
      startBoneGame();
    }

    else if (
      mx >= 410 && mx <= 595 &&
      my >= 455 && my <= 500
    ) {
      currentScreen = SCREEN_GAME_MENU;
    }
  }
}


// =====================================
// 記憶翻牌：開始遊戲
// =====================================

void startMemoryGame() {

  currentScreen = SCREEN_MEMORY_GAME;

  for (int i = 0; i < MEMORY_CARD_COUNT; i++) {
    memoryCards[i] = i % MEMORY_PAIR_COUNT;
    memoryRevealed[i] = false;
    memoryMatched[i] = false;
  }

  for (int i = MEMORY_CARD_COUNT - 1; i > 0; i--) {

    int j = int(random(i + 1));

    int temp = memoryCards[i];
    memoryCards[i] = memoryCards[j];
    memoryCards[j] = temp;
  }

  memoryFirstCard = -1;
  memorySecondCard = -1;

  memoryMatchedPairs = 0;
  memoryFlipCount = 0;
  memoryHideTime = 0;

  memoryWaitingToHide = false;
  memoryGameWon = false;
  memoryGameLost = false;

  memoryGameStartTime = millis();

  println("記憶翻牌開始！限時 30 秒！");
}


// =====================================
// 記憶翻牌：遊戲畫面
// =====================================

void drawMemoryGame() {

  drawGameCenterBackground();
  drawSparkles();

  noStroke();
  fill(15, 35, 75, 145);
  rect(35, 75, 730, 475, 24);

  fill(255, 255, 255, 242);
  rect(45, 85, 710, 455, 20);

  textFont(boldFont);
  textAlign(CENTER, CENTER);
  fill(45, 80, 120);
  textSize(27);
  text("記憶翻牌", 400, 42);

  int elapsed = (millis() - memoryGameStartTime) / 1000;
  int remaining = max(0, MEMORY_GAME_DURATION - elapsed);

  if (!memoryGameWon && !memoryGameLost && remaining <= 0) {

    memoryGameLost = true;
    memoryWaitingToHide = false;
    memoryFirstCard = -1;
    memorySecondCard = -1;

    println("記憶翻牌失敗！時間到！");
  }

  noStroke();
  fill(229, 241, 251);

  rect(70, 105, 205, 43, 13);
  rect(295, 105, 190, 43, 13);
  rect(505, 105, 220, 43, 13);

  textFont(uiFont);
  textAlign(CENTER, CENTER);
  textSize(16);
  fill(55, 85, 120);

  text("配對：" + memoryMatchedPairs + " / 6", 172, 126);
  text("翻牌：" + memoryFlipCount + " 次", 390, 126);

  if (remaining <= 10) fill(205, 65, 65);
  else fill(55, 85, 120);

  text("時間：" + remaining + " 秒", 615, 126);

  noStroke();
  fill(220, 230, 240);
  rect(255, 157, 290, 9, 5);

  if (remaining <= 10) fill(225, 90, 90);
  else fill(100, 170, 215);

  rect(
    255,
    157,
    290 * remaining / float(MEMORY_GAME_DURATION),
    9,
    5
  );

  fill(65, 119, 173, 235);
  rect(675, 18, 105, 40, 12);

  fill(255);
  textSize(14);
  text("返回選單", 727, 38);

  fill(80, 100, 125);
  textSize(14);
  text("30 秒內完成全部配對！加油！", 400, 181);

  if (
    memoryWaitingToHide &&
    millis() - memoryHideTime >= 850
  ) {

    memoryRevealed[memoryFirstCard] = false;
    memoryRevealed[memorySecondCard] = false;

    memoryFirstCard = -1;
    memorySecondCard = -1;

    memoryWaitingToHide = false;
  }

  float cardW = 132;
  float cardH = 91;
  float gapX = 24;
  float gapY = 17;
  float startX = 82;
  float startY = 205;

  for (int i = 0; i < MEMORY_CARD_COUNT; i++) {

    int col = i % 4;
    int row = i / 4;

    float x = startX + col * (cardW + gapX);
    float y = startY + row * (cardH + gapY);

    drawMemoryCard(i, x, y, cardW, cardH);
  }

  if (memoryGameWon) {
    drawMemoryEndPanel(true);
  }
  else if (memoryGameLost) {
    drawMemoryEndPanel(false);
  }
}


// =====================================
// 繪製單張記憶卡
// =====================================

void drawMemoryCard(int index, float x, float y, float w, float h) {

  boolean faceUp = memoryRevealed[index] || memoryMatched[index];

  float mx = logicalMouseX();
  float my = logicalMouseY();

  boolean hovered =
    mx >= x && mx <= x + w &&
    my >= y && my <= y + h &&
    !memoryMatched[index] &&
    !faceUp &&
    !memoryWaitingToHide &&
    !memoryGameWon &&
    !memoryGameLost;

  noStroke();
  fill(30, 55, 85, 48);
  rect(x + 4, y + 5, w, h, 16);

  if (faceUp) fill(255, 250, 235);
  else if (hovered) fill(190, 222, 245);
  else fill(157, 195, 225);

  rect(x, y, w, h, 16);

  stroke(255, 255, 255, 235);
  strokeWeight(2.5);
  noFill();
  rect(x + 3, y + 3, w - 6, h - 6, 13);

  if (faceUp) {

    noStroke();
    fill(255, 255, 255, 120);
    rect(x + 8, y + 8, w - 16, h - 16, 11);

    fill(240, 226, 198, 125);
    ellipse(x + w / 2, y + 39, 64, 58);

    drawMemorySymbol(memoryCards[index], x + w / 2, y + 38);

    textFont(boldFont);
    textAlign(CENTER, CENTER);
    textSize(13);
    fill(75, 90, 110);

    text(getMemoryName(memoryCards[index]), x + w / 2, y + 75);
  }
  else {

    drawMemoryCardBack(x, y, w, h, hovered);
  }

  if (memoryMatched[index]) {

    noStroke();
    fill(90, 175, 135);
    ellipse(x + w - 13, y + 13, 21, 21);

    fill(255);
    textFont(boldFont);
    textSize(13);
    text("✓", x + w - 13, y + 13);
  }
}


// =====================================
// 卡片背面裝飾
// =====================================

void drawMemoryCardBack(float x, float y, float w, float h, boolean hovered) {

  noStroke();
  fill(255, 255, 255, 105);
  rect(x + 9, y + 9, w - 18, h - 18, 10);

  stroke(255, 255, 255, 155);
  strokeWeight(1);
  noFill();
  rect(x + 14, y + 14, w - 28, h - 28, 8);

  noStroke();
  fill(255, 255, 255, hovered ? 235 : 205);
  ellipse(x + w / 2, y + 40, 39, 39);

  fill(91, 143, 185);
  starShape(x + w / 2, y + 40, 7, 15, 5);

  fill(255, 255, 255, 220);

  ellipse(x + 25, y + 25, 4, 4);
  ellipse(x + w - 25, y + 25, 4, 4);
  ellipse(x + 25, y + h - 25, 4, 4);
  ellipse(x + w - 25, y + h - 25, 4, 4);

  fill(255, 255, 255, 235);
  textFont(boldFont);
  textAlign(CENTER, CENTER);
  textSize(10);
  text("HUSKY PET", x + w / 2, y + 72);
}


// =====================================
// 六種精緻配對圖案
// =====================================

void drawMemorySymbol(int type, float x, float y) {

  pushMatrix();
  translate(x, y);
  noStroke();

  if (type == 0) {

    fill(190, 145, 75, 70);
    rect(-20, -5, 40, 13, 7);

    fill(255, 220, 150);
    rect(-19, -7, 38, 13, 7);

    ellipse(-18, -9, 16, 16);
    ellipse(-18, 8, 16, 16);
    ellipse(18, -9, 16, 16);
    ellipse(18, 8, 16, 16);

    fill(255, 245, 215, 180);
    ellipse(-18, -10, 5, 5);
    ellipse(18, -10, 5, 5);
  }

  else if (type == 1) {

    fill(220, 125, 150);

    ellipse(0, 8, 29, 24);

    ellipse(-15, -9, 13, 16);
    ellipse(-5, -16, 13, 16);
    ellipse(7, -16, 13, 16);
    ellipse(17, -8, 13, 16);

    fill(255, 220, 225, 150);
    ellipse(-5, 4, 8, 5);
  }

  else if (type == 2) {

    fill(75, 155, 190);
    triangle(12, 0, 29, -14, 29, 14);

    fill(115, 195, 215);
    ellipse(-3, 0, 38, 27);

    fill(255);
    ellipse(-12, -5, 7, 7);

    fill(45, 75, 95);
    ellipse(-12, -5, 3, 3);

    stroke(255, 255, 255, 190);
    strokeWeight(2);

    line(-1, -10, -1, 10);
    line(5, -8, 5, 8);

    noStroke();
    fill(255, 255, 255, 120);
    ellipse(-9, -10, 10, 4);
  }

  else if (type == 3) {

    fill(245, 190, 85, 65);
    ellipse(0, 0, 53, 53);

    fill(255, 194, 75);
    starShape(0, 0, 11, 25, 5);

    fill(255, 240, 190);
    ellipse(-4, -8, 6, 6);
  }

  else if (type == 4) {

    fill(90, 145, 205);
    ellipse(0, 0, 43, 43);

    fill(130, 190, 225);
    ellipse(0, 0, 34, 34);

    noFill();
    stroke(255, 255, 255, 235);
    strokeWeight(3);

    arc(0, 0, 25, 37, -HALF_PI, HALF_PI);
    arc(0, 0, 25, 37, HALF_PI, PI + HALF_PI);

    noStroke();
    fill(255, 255, 255, 190);
    ellipse(-9, -10, 9, 6);
  }

  else if (type == 5) {

    fill(105, 120, 145);

    triangle(-21, -4, -18, -29, -2, -16);
    triangle(21, -4, 18, -29, 2, -16);

    fill(155, 165, 180);
    ellipse(0, 0, 44, 42);

    fill(245, 243, 232);
    ellipse(0, 8, 31, 27);
    ellipse(0, -9, 19, 22);

    fill(90, 165, 220);
    ellipse(-9, -1, 7, 9);
    ellipse(9, -1, 7, 9);

    fill(255);
    ellipse(-10, -3, 2.5, 3);
    ellipse(8, -3, 2.5, 3);

    fill(55, 60, 70);
    ellipse(0, 12, 7, 5);

    stroke(95, 85, 90);
    strokeWeight(1.5);

    line(0, 15, 0, 19);
    line(-4, 19, 0, 17);
    line(0, 17, 4, 19);
  }

  popMatrix();
}


// =====================================
// 星星圖案
// =====================================

void starShape(float x, float y, float innerRadius, float outerRadius, int points) {

  beginShape();

  for (int i = 0; i < points * 2; i++) {

    float angle = -HALF_PI + i * PI / points;

    float radius =
      (i % 2 == 0) ? outerRadius : innerRadius;

    vertex(
      x + cos(angle) * radius,
      y + sin(angle) * radius
    );
  }

  endShape(CLOSE);
}


// =====================================
// 圖案名稱
// =====================================

String getMemoryName(int type) {

  if (type == 0) return "骨頭";
  if (type == 1) return "肉球";
  if (type == 2) return "魚魚";
  if (type == 3) return "星星";
  if (type == 4) return "球球";
  if (type == 5) return "小哈";

  return "圖案";
}


// =====================================
// 記憶翻牌：點擊卡片
// =====================================

void memoryCardClicked(float mx, float my) {

  if (
    memoryGameWon ||
    memoryGameLost ||
    memoryWaitingToHide
  ) return;

  float cardW = 132;
  float cardH = 91;

  float gapX = 24;
  float gapY = 17;

  float startX = 82;
  float startY = 205;

  for (int i = 0; i < MEMORY_CARD_COUNT; i++) {

    int col = i % 4;
    int row = i / 4;

    float x = startX + col * (cardW + gapX);
    float y = startY + row * (cardH + gapY);

    if (
      mx >= x && mx <= x + cardW &&
      my >= y && my <= y + cardH
    ) {

      if (memoryMatched[i] || memoryRevealed[i]) return;

      memoryRevealed[i] = true;
      memoryFlipCount++;

      if (memoryFirstCard == -1) {

        memoryFirstCard = i;
      }
      else {

        memorySecondCard = i;

        if (
          memoryCards[memoryFirstCard] ==
          memoryCards[memorySecondCard]
        ) {

          memoryMatched[memoryFirstCard] = true;
          memoryMatched[memorySecondCard] = true;

          memoryMatchedPairs++;

          memoryFirstCard = -1;
          memorySecondCard = -1;

          if (memoryMatchedPairs == MEMORY_PAIR_COUNT) {
            memoryGameWon = true;
          }
        }
        else {

          memoryWaitingToHide = true;
          memoryHideTime = millis();
        }
      }

      return;
    }
  }
}


// =====================================
// 記憶翻牌：成功 / 失敗畫面
// =====================================

void drawMemoryEndPanel(boolean won) {

  noStroke();
  fill(15, 30, 55, 115);
  rect(45, 85, 710, 455, 20);

  fill(255, 250, 238, 248);
  rect(155, 160, 490, 320, 27);

  if (won) {

    fill(255, 224, 155, 115);
    ellipse(400, 235, 105, 105);

    fill(245, 185, 75);
    starShape(400, 235, 19, 43, 5);

    fill(55, 105, 145);
    textFont(boldFont);
    textAlign(CENTER, CENTER);
    textSize(29);

    text("太棒了！挑戰成功！", 400, 315);

    fill(85, 105, 125);
    textFont(uiFont);
    textSize(17);

    text("你在 30 秒內完成全部配對！", 400, 354);
    text("總共翻牌 " + memoryFlipCount + " 次", 400, 383);
  }

  else {

    fill(245, 205, 205, 150);
    ellipse(400, 235, 105, 105);

    fill(210, 125, 115);

    rect(380, 207, 40, 5, 3);
    rect(380, 258, 40, 5, 3);

    stroke(210, 125, 115);
    strokeWeight(4);

    line(384, 212, 416, 258);
    line(416, 212, 384, 258);

    noStroke();
    fill(245, 190, 125);

    triangle(389, 216, 411, 216, 400, 234);
    triangle(389, 254, 411, 254, 400, 237);

    fill(190, 75, 75);
    textFont(boldFont);
    textAlign(CENTER, CENTER);
    textSize(31);

    text("時間到！挑戰失敗", 400, 315);

    fill(85, 105, 125);
    textFont(uiFont);
    textSize(17);

    text("再多練習幾次，就能記住所有圖案！", 400, 354);
    text("目前完成 " + memoryMatchedPairs + " / 6 組配對", 400, 383);
  }

  noStroke();
  fill(75, 133, 181);
  rect(205, 420, 180, 42, 14);

  fill(255);
  textFont(uiFont);
  textAlign(CENTER, CENTER);
  textSize(16);
  text("再挑戰一次", 295, 441);

  fill(110, 145, 175);
  rect(415, 420, 180, 42, 14);

  fill(255);
  text("返回遊戲中心", 505, 441);
}


// =====================================
// 記憶翻牌：滑鼠點擊處理
// =====================================

void handleMemoryGameClick(float mx, float my) {

  if (
    mx >= 675 && mx <= 780 &&
    my >= 18 && my <= 58
  ) {

    currentScreen = SCREEN_GAME_MENU;
    return;
  }

  if (memoryGameWon || memoryGameLost) {

    if (
      mx >= 205 && mx <= 385 &&
      my >= 420 && my <= 462
    ) {

      startMemoryGame();
      return;
    }

    if (
      mx >= 415 && mx <= 595 &&
      my >= 420 && my <= 462
    ) {

      currentScreen = SCREEN_GAME_MENU;
      return;
    }

    return;
  }

  memoryCardClicked(mx, my);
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
// 狀態欄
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

void drawBar(String label, int value, float x, float y) {

  textFont(uiFont);
  fill(50);
  textAlign(LEFT);
  textSize(16);

  text(label + "  " + value + "/100", x, y);

  noStroke();
  fill(205, 210, 220);
  rect(x, y + 10, 210, 14, 7);

  if (value >= 60) fill(70, 175, 125);
  else if (value >= 30) fill(235, 175, 70);
  else fill(220, 85, 85);

  rect(x, y + 10, 210 * value / 100.0, 14, 7);
}


// =====================================
// Arduino 序列通訊
// =====================================

void serialEvent(Serial port) {

  String command = port.readStringUntil('\n');

  if (command != null) {

    command = trim(command);

    println("Received: " + command);

    if (currentScreen == SCREEN_BONE_GAME) {

      if (
        command.equals("MOVE_LEFT") ||
        command.equals("MOVE_RIGHT") ||
        command.equals("IDLE")
      ) {

        gameMoveDirection = command;
      }
    }

    else if (
      currentScreen == SCREEN_HOME &&
      !command.equals(currentAction)
    ) {

      changeAction(command);
    }
  }
}


// =====================================
// 寵物動作
// =====================================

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
// 寵物數值更新
// =====================================

void updatePetStats() {

  long now = System.currentTimeMillis();

  boolean changed = false;

  long hungerElapsed = now - lastHungerTime;

  if (hungerElapsed >= HUNGER_INTERVAL) {

    int decrease = (int)(hungerElapsed / HUNGER_INTERVAL);

    hunger = max(0, hunger - decrease);

    lastHungerTime += decrease * HUNGER_INTERVAL;

    changed = true;
  }

  long moodElapsed = now - lastMoodTime;

  if (moodElapsed >= MOOD_INTERVAL) {

    int decrease = (int)(moodElapsed / MOOD_INTERVAL);

    mood = max(0, mood - decrease);

    lastMoodTime += decrease * MOOD_INTERVAL;

    changed = true;
  }

  if (changed) {
    savePetData();
  }
}


// =====================================
// 儲存資料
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
// 讀取資料
// =====================================

void loadPetData() {

  String[] data = loadStrings("petData.txt");

  if (data != null && data.length >= 5) {

    try {

      hunger = constrain(Integer.parseInt(data[0]), 0, 100);
      mood = constrain(Integer.parseInt(data[1]), 0, 100);
      energy = constrain(Integer.parseInt(data[2]), 0, 100);

      lastHungerTime = Long.parseLong(data[3]);
      lastMoodTime = Long.parseLong(data[4]);

      println("已讀取上次寵物紀錄！");

      updatePetStats();
    }

    catch (Exception e) {

      println("紀錄讀取失敗，重新設定數值。");

      resetPetData();
    }
  }

  else {

    println("第一次啟動哈士奇電子寵物！");

    resetPetData();
  }
}


// =====================================
// 重設資料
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
// 動作中文名稱
// =====================================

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


// =====================================
// 圖片檢查
// =====================================

void checkImages() {

  if (bgImg == null) println("Missing: home_bg.png");

  if (idleImg == null) println("Missing: idle.png");
  if (eatImg == null) println("Missing: eat.png");
  if (playImg == null) println("Missing: play.png");
  if (sleepImg == null) println("Missing: sleep.png");
  if (howlImg == null) println("Missing: howl.png");
  if (moveImg == null) println("Missing: move.png");

  if (gameCenterBgImg == null) {
    println("Missing: game_center_bg.png");
  }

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
