
import processing.serial.*;
import java.util.ArrayList;
import javax.sound.sampled.*;
import java.io.File;

Serial myPort;

// 全程背景音樂
Clip backgroundMusic;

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

// 玩家累積金幣（成功通關獎勵）
int playerCoins = 0;
boolean memoryCoinAwarded = false;
boolean mazeCoinAwarded = false;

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
final int SCREEN_BALL_GAME = 6;
final int SCREEN_BALL_RESULT = 7;
final int SCREEN_MAZE_GAME = 8;
final int SCREEN_MAZE_RESULT = 9;
final int SCREEN_SHOP = 10;
final int SCREEN_GAME_RULES = 11;

int currentScreen = SCREEN_HOME;
String selectedGameName = "";

// 遊戲商店：低價到高價的裝扮與用品，購買紀錄永久保存
final int SHOP_ITEM_COUNT = 6;
String[] shopItemNames = {"蝴蝶結", "小領巾", "星星髮飾", "皇冠", "魔法披風", "鑽石項圈"};
String[] shopItemIcons = {"🎀", "🧣", "⭐", "👑", "🪄", "💎"};
int[] shopItemPrices = {15, 30, 50, 100, 180, 300};
boolean[] shopItemOwned = new boolean[SHOP_ITEM_COUNT];
int equippedShopItem = -1;
int shopDragItem = -1;
boolean shopDragging = false;
float shopDragX = 0, shopDragY = 0;
boolean showWardrobe = false;
float[] shopItemPlaceX = new float[SHOP_ITEM_COUNT];
float[] shopItemPlaceY = new float[SHOP_ITEM_COUNT];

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

// 接球遊戲資料
ArrayList<FlyingBall> flyingBalls = new ArrayList<FlyingBall>();
final int BALL_GAME_DURATION = 60;
int ballGameStartTime = 0;
int ballLastSpawnTime = 0;
int ballSpawnInterval = 950;
int ballScore = 0;
int ballMissCount = 0;
boolean ballGameFinished = false;
float ballBaseSpeed = 220;

// 迷宮尋寶資料
final int MAZE_COLS = 15;
final int MAZE_ROWS = 11;
final float MAZE_CELL_SIZE = 32;
final float MAZE_ORIGIN_X = 160;
final float MAZE_ORIGIN_Y = 178;
final int MAZE_MOVE_INTERVAL = 155;
final int MAZE_GAME_DURATION = 60;
final int MAZE_TRAP_CYCLE_MS = 2200;

// 進階 15 x 11 迷宮：# 牆壁、T 陷阱、S 起點、E 出口；骨頭座標另行設定
String[] mazeLayout = {
  "###############",
  "#S#.....T....T#",
  "#.#########.#.#",
  "#..T..T..T..#.#",
  "#############.#",
  "#.#.T..T..#.T.#",
  "#.#.#####.#.###",
  "#.#.#.T.#...#.#",
  "#.#.#.#.#####.#",
  "#.T...#...T..E#",
  "###############"
};

int mazeHuskyCol = 1;
int mazeHuskyRow = 1;
int mazeBoneCount = 0;
int mazeSteps = 0;
int mazeLastMoveTime = 0;
int mazeStartTime = 0;
int mazePenaltySeconds = 0;
int mazeLives = 3;
int mazeInvulnerableUntil = 0;
String mazeMoveDirection = "IDLE";
boolean mazeFinished = false;
boolean mazeWon = false;
boolean[] mazeBoneCollected = new boolean[3];
int[][] mazeBonePositions = {
  {12, 1},  // 右上方：需要先穿越上方長廊
  {7, 7},   // 迷宮中央：位於轉折區域
  {4, 9}    // 左下方：需要繞行底部通道
};


// =====================================
// 初始化
// =====================================

void setup() {
  for (int i=0; i<SHOP_ITEM_COUNT; i++) { shopItemPlaceX[i]=-1; shopItemPlaceY[i]=-1; }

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

  // 啟動背景音樂（從首頁開始播放，切換畫面時持續播放）
  startBackgroundMusic();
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
  else if (currentScreen == SCREEN_BALL_GAME) {
    drawBallGame();
  }
  else if (currentScreen == SCREEN_BALL_RESULT) {
    drawBallGameResult();
  }
  else if (currentScreen == SCREEN_MAZE_GAME) {
    drawMazeGame();
  }
  else if (currentScreen == SCREEN_MAZE_RESULT) {
    drawMazeResult();
  }
  else if (currentScreen == SCREEN_SHOP) {
    drawPetShop();
  }
  else if (currentScreen == SCREEN_GAME_RULES) {
    drawGameRulesScreen();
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
  drawShopIconButton(28, 155, 86);
  drawRuleNoteButton(28, 260, 86);

  // 將衣櫃預覽區的自由放置座標同步到大廳小哈身上。
  // 預覽小哈為 175x175，主畫面小哈為 300x300，因此依比例放大位置與物件。
  float outfitScale = 300.0 / 175.0;
  for (int i = 0; i < SHOP_ITEM_COUNT; i++) {
    if (shopItemOwned[i] && shopItemPlaceX[i] >= 0 && shopItemPlaceY[i] >= 0) {
      float homeX = huskyX + (shopItemPlaceX[i] - 617.0) * outfitScale;
      float homeY = huskyY + (shopItemPlaceY[i] - 315.0) * outfitScale;
      drawShopItemIcon(i, homeX, homeY, 0.85 * outfitScale);
    }
  }

  // 金幣餘額：金色圓形金幣圖示 + 累積數字（不顯示單位）
  noStroke();
  fill(255, 235, 175, 230);
  rect(625, 165, 150, 38, 14);
  drawCoinIcon(650, 184, 25);
  fill(115, 80, 25);
  textFont(uiFont);
  textAlign(LEFT, CENTER);
  textSize(18);
  text(str(playerCoins), 670, 184);
}


// =====================================
// 金幣圖示：以繪圖方式呈現，避免 emoji 字型顯示問題
// =====================================
void drawCoinIcon(float x, float y, float size) {
  pushStyle();
  noStroke();
  fill(190, 125, 25);
  ellipse(x, y, size, size);
  fill(255, 205, 65);
  ellipse(x, y, size * 0.82, size * 0.82);
  noFill();
  stroke(255, 235, 145);
  strokeWeight(max(1, size * 0.06));
  ellipse(x, y, size * 0.68, size * 0.68);
  noStroke();
  fill(155, 95, 15);
  textFont(boldFont);
  textAlign(CENTER, CENTER);
  textSize(size * 0.52);
  text("$", x, y + 1);
  popStyle();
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

  // 遊戲中心也使用金幣圖示與數字
  drawCoinIcon(700, 55, 24);
  textFont(uiFont);
  textAlign(LEFT, CENTER);
  textSize(17);
  fill(255, 240, 185);
  text(str(playerCoins), 718, 55);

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

// =====================================
// 寵物商店：購買並裝備小哈的裝扮與用品
// =====================================

void drawPetShop() {
  drawGameCenterBackground();
  drawSparkles();
  noStroke(); fill(255,255,255,232); rect(55,65,690,465,25);
  textFont(boldFont); textAlign(CENTER,CENTER); fill(80,65,105); textSize(27);
  text(showWardrobe ? "小哈的專屬衣櫃" : "小哈的裝扮商店", 400, 100);
  drawCoinIcon(625,101,27); textFont(uiFont); textAlign(LEFT,CENTER); textSize(18); fill(115,80,25); text(str(playerCoins),646,101);
  // 模式切換
  drawMagicButton(showWardrobe ? "返回商店" : "打開衣櫃", 80, 115, 140, 35);
  textAlign(CENTER,CENTER); textSize(13); fill(95,105,125);
  text(showWardrobe ? "已購買的物品都收納在這裡；點選後拖曳到小哈身上自由放置。" : "點選商品購買；已購買物品會自動收進衣櫃。", 410, 135);

  // 物品清單以兩欄排列，右側留給完整寵物預覽
  for (int i=0; i<SHOP_ITEM_COUNT; i++) {
    if (showWardrobe && !shopItemOwned[i]) continue;
    int visibleIndex = 0;
    for (int j=0; j<i; j++) if (!showWardrobe || shopItemOwned[j]) visibleIndex++;
    int col=visibleIndex%2, row=visibleIndex/2;
    float x=80+col*205, y=160+row*105;
    pushStyle(); noStroke(); fill(247,244,255); rect(x,y,185,90,15);
    stroke(220,210,240); strokeWeight(1.4); noFill(); rect(x,y,185,90,15);
    textFont(uiFont); textAlign(CENTER,CENTER); fill(90,80,110); textSize(14); text(shopItemNames[i],x+92,y+17);
    drawShopItemIcon(i,x+92,y+43,0.82);
    textSize(12); fill(shopItemOwned[i] ? (equippedShopItem==i?color(90,155,115):color(85,135,185)) : (playerCoins>=shopItemPrices[i]?color(90,155,115):color(170,170,180)));
    text(showWardrobe ? (equippedShopItem==i ? "已裝備・拖曳調整位置" : "衣櫃・點選拖曳穿戴") : (shopItemOwned[i] ? "已購買・點擊裝備" : "價格："+shopItemPrices[i]+" 金幣"),x+92,y+75);
    popStyle();
  }

  // 寵物預覽：放置區限制在哈士奇圖片本身
  pushStyle(); noStroke(); fill(238,248,255,235); rect(500,160,235,295,18); stroke(185,215,235); noFill(); rect(500,160,235,295,18);
  textFont(boldFont); textAlign(CENTER,CENTER); fill(75,105,135); textSize(16); text("小哈換裝區",617,181);
  if (idleImg!=null) { imageMode(CENTER); image(idleImg,617,315,175,175); imageMode(CORNER); }
  for (int i=0;i<SHOP_ITEM_COUNT;i++) if (shopItemOwned[i] && shopItemPlaceX[i]>=0) drawShopItemIcon(i,shopItemPlaceX[i],shopItemPlaceY[i],0.85);
  textFont(uiFont); textSize(12); fill(75,105,135); text("拖曳物品到小哈身上自由放置",617,425);
  popStyle();
  if (shopDragging && shopDragItem>=0) drawShopItemIcon(shopDragItem,shopDragX,shopDragY,1.0);
  drawMagicButton("返回主畫面",285,465,230,45);
}

// 商店裝扮圖示：以原生圖形繪製，不依賴 emoji 字型
void drawShopItemIcon(int itemIndex, float cx, float cy, float scaleFactor) {
  pushMatrix();
  pushStyle();
  translate(cx, cy);
  scale(scaleFactor);
  noStroke();

  if (itemIndex == 0) { // 蝴蝶結
    fill(235, 105, 155);
    ellipse(-13, 0, 25, 22);
    ellipse(13, 0, 25, 22);
    fill(255, 190, 215);
    ellipse(0, 0, 11, 13);
    fill(190, 65, 115);
    ellipse(-13, 0, 12, 10);
    ellipse(13, 0, 12, 10);
  } else if (itemIndex == 1) { // 小領巾
    fill(80, 175, 220);
    rect(-21, -11, 42, 13, 5);
    triangle(-16, 1, 16, 1, 0, 23);
    fill(155, 225, 245);
    triangle(-9, 3, 9, 3, 0, 15);
  } else if (itemIndex == 2) { // 星星髮飾
    fill(255, 205, 55);
    drawShopStar(0, 0, 23, 10);
    fill(255, 240, 160);
    ellipse(-5, -7, 5, 5);
  } else if (itemIndex == 3) { // 皇冠
    fill(255, 195, 45);
    beginShape();
    vertex(-23, 13);
    vertex(-20, -12);
    vertex(-8, 2);
    vertex(0, -21);
    vertex(9, 2);
    vertex(21, -12);
    vertex(23, 13);
    endShape(CLOSE);
    fill(255, 230, 125);
    rect(-23, 12, 46, 8, 3);
    fill(235, 90, 115);
    ellipse(0, 5, 7, 7);
  } else if (itemIndex == 4) { // 魔法披風
    fill(135, 100, 210);
    triangle(-20, -17, 20, -17, 0, 24);
    fill(190, 165, 245);
    triangle(-11, -13, 11, -13, 0, 15);
    fill(255, 220, 90);
    ellipse(0, -15, 9, 9);
  } else if (itemIndex == 5) { // 鑽石項圈
    fill(75, 190, 190);
    arc(0, 0, 44, 30, 0, PI);
    fill(90, 225, 225);
    triangle(-21, 0, 21, 0, 0, 17);
    fill(110, 185, 255);
    beginShape();
    vertex(0, 5);
    vertex(-8, 13);
    vertex(0, 23);
    vertex(8, 13);
    endShape(CLOSE);
    fill(225, 250, 255);
    ellipse(-3, 10, 4, 4);
  }

  popStyle();
  popMatrix();
}

void drawShopStar(float cx, float cy, float outerRadius, float innerRadius) {
  beginShape();
  for (int i = 0; i < 10; i++) {
    float angle = -HALF_PI + i * PI / 5.0;
    float radius = (i % 2 == 0) ? outerRadius : innerRadius;
    vertex(cx + cos(angle) * radius, cy + sin(angle) * radius);
  }
  endShape(CLOSE);
}

void handlePetShopClick(float mx, float my) {
  if (mx>=285 && mx<=515 && my>=465 && my<=510) { currentScreen=SCREEN_HOME; shopDragging=false; shopDragItem=-1; return; }
  if (mx>=80 && mx<=220 && my>=115 && my<=150) { showWardrobe=!showWardrobe; shopDragging=false; shopDragItem=-1; return; }
  for (int i=0;i<SHOP_ITEM_COUNT;i++) {
    if (showWardrobe && !shopItemOwned[i]) continue;
    int vi=0; for(int j=0;j<i;j++) if(!showWardrobe || shopItemOwned[j]) vi++;
    int col=vi%2,row=vi/2; float x=80+col*205,y=160+row*105;
    if(mx>=x && mx<=x+185 && my>=y && my<=y+90) {
      if(shopItemOwned[i]) { shopDragItem=i; shopDragging=true; shopDragX=mx; shopDragY=my; }
      else if(playerCoins>=shopItemPrices[i]) { playerCoins-=shopItemPrices[i]; shopItemOwned[i]=true; equippedShopItem=i; shopItemPlaceX[i]=617; shopItemPlaceY[i]=315; savePetData(); }
      else println("金幣不足，無法購買："+shopItemNames[i]);
      return;
    }
  }
}

void mouseDragged() {
  if(currentScreen==SCREEN_SHOP && shopDragging && shopDragItem>=0) { shopDragX=logicalMouseX(); shopDragY=logicalMouseY(); }
}

void mouseReleased() {
  if(currentScreen==SCREEN_SHOP && shopDragging && shopDragItem>=0) {
    float mx=logicalMouseX(), my=logicalMouseY();

    // 拖回衣櫃左側物品收納區，即可脫下裝扮；物品仍保留在已購清單
    boolean droppedIntoWardrobe = showWardrobe
      && mx >= 80 && mx <= 470
      && my >= 160 && my <= 455;

    // 拖曳到小哈預覽圖範圍即可穿戴或重新調整位置
    boolean droppedOnHusky = mx >= 535 && mx <= 700
      && my >= 230 && my <= 400;

    if(droppedIntoWardrobe) {
      shopItemPlaceX[shopDragItem] = -1;
      shopItemPlaceY[shopDragItem] = -1;
      if(equippedShopItem == shopDragItem) equippedShopItem = -1;
      savePetData();
      println("已脫下"+shopItemNames[shopDragItem]+"，物品仍保留在衣櫃。");
    } else if(droppedOnHusky) {
      equippedShopItem=shopDragItem;
      shopItemPlaceX[shopDragItem]=mx;
      shopItemPlaceY[shopDragItem]=my;
      savePetData();
      println("已將"+shopItemNames[shopDragItem]+"放置在小哈身上。");
    }

    shopDragging=false;
    shopDragItem=-1;
  }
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

// =====================================
// 大廳左側商店圖示按鈕
// =====================================
void drawShopIconButton(float x, float y, float size) {
  float mx = logicalMouseX();
  float my = logicalMouseY();
  boolean hovered = mx >= x && mx <= x + size && my >= y && my <= y + size;

  pushStyle();
  noStroke();
  fill(20, 55, 100, 65);
  rect(x + 3, y + 4, size, size, 18);
  fill(hovered ? color(70, 145, 205) : color(55, 125, 185));
  rect(x, y, size, size, 18);
  stroke(255, 235);
  strokeWeight(2);
  noFill();
  rect(x + 1, y + 1, size - 2, size - 2, 18);

  // 店面屋頂遮棚
  float cx = x + size * 0.5;
  float top = y + size * 0.22;
  noStroke();
  fill(255, 220, 135);
  rect(cx - size * 0.31, top + size * 0.20, size * 0.62, size * 0.12, 4);
  fill(255, 245, 220);
  quad(cx - size * 0.34, top + size * 0.20,
       cx - size * 0.25, top,
       cx + size * 0.25, top,
       cx + size * 0.34, top + size * 0.20);
  fill(230, 105, 125);
  for (int k = 0; k < 4; k++) {
    rect(cx - size * 0.30 + k * size * 0.15, top + size * 0.06,
         size * 0.15, size * 0.14, 3);
  }

  // 店面主體、門窗
  fill(255, 250, 235);
  rect(cx - size * 0.25, top + size * 0.30, size * 0.50, size * 0.30, 5);
  fill(105, 175, 215);
  rect(cx - size * 0.17, top + size * 0.35, size * 0.14, size * 0.14, 3);
  fill(195, 145, 90);
  rect(cx + size * 0.03, top + size * 0.37, size * 0.13, size * 0.23, 3);
  fill(255, 220, 135);
  ellipse(cx + size * 0.12, top + size * 0.49, size * 0.025, size * 0.025);
  popStyle();
}

// 大廳遊戲規則紙條圖示按鈕
void drawRuleNoteButton(float x, float y, float size) {
  float mx = logicalMouseX();
  float my = logicalMouseY();
  boolean hovered = mx >= x && mx <= x + size && my >= y && my <= y + size;

  pushStyle();
  noStroke();
  fill(20, 55, 100, 65);
  rect(x + 3, y + 4, size, size, 18);
  fill(hovered ? color(70, 145, 205) : color(55, 125, 185));
  rect(x, y, size, size, 18);
  stroke(255, 235);
  strokeWeight(2);
  noFill();
  rect(x + 1, y + 1, size - 2, size - 2, 18);

  // 紙張、折角、文字線條：以圖形繪製避免 emoji 字型缺字
  float paperW = size * 0.48;
  float paperH = size * 0.62;
  float px = x + (size - paperW) * 0.5;
  float py = y + size * 0.18;
  noStroke();
  fill(255, 248, 225);
  rect(px, py, paperW, paperH, 5);
  fill(235, 220, 185);
  triangle(px + paperW * 0.72, py, px + paperW, py + paperH * 0.20, px + paperW * 0.72, py + paperH * 0.20);
  stroke(120, 160, 195);
  strokeWeight(max(1.5, size * 0.025));
  line(px + paperW * 0.16, py + paperH * 0.35, px + paperW * 0.65, py + paperH * 0.35);
  line(px + paperW * 0.16, py + paperH * 0.52, px + paperW * 0.78, py + paperH * 0.52);
  line(px + paperW * 0.16, py + paperH * 0.69, px + paperW * 0.60, py + paperH * 0.69);
  popStyle();
}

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
    awardGameCoins("骨頭接接樂");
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
// 接球遊戲：開始遊戲
// =====================================

void startBallGame() {

  currentScreen = SCREEN_BALL_GAME;
  flyingBalls.clear();

  ballScore = 0;
  ballMissCount = 0;
  ballGameFinished = false;

  gameHuskyX = 400;
  gameHuskyY = 470;
  gameMoveDirection = "IDLE";
  keyboardLeft = false;
  keyboardRight = false;

  ballGameStartTime = millis();
  ballLastSpawnTime = millis();
  ballSpawnInterval = 950;
  ballBaseSpeed = 220;

  lastFrameMillis = millis();

  println("接球遊戲開始！");
}


// =====================================
// 接球遊戲：遊戲畫面
// =====================================

void drawBallGame() {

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
  text("接球遊戲", 400, 42);

  int elapsedSeconds = (millis() - ballGameStartTime) / 1000;
  int remainingTime = max(0, BALL_GAME_DURATION - elapsedSeconds);

  fill(255, 255, 255, 225);
  rect(55, 90, 180, 48, 14);
  rect(310, 90, 180, 48, 14);
  rect(565, 90, 180, 48, 14);

  textFont(uiFont);
  textSize(18);
  fill(35, 55, 85);
  textAlign(CENTER, CENTER);
  text("分數：" + ballScore, 145, 114);
  text("剩餘時間：" + remainingTime, 400, 114);
  text("漏接：" + ballMissCount, 655, 114);

  textSize(14);
  fill(255);
  text("搖桿左右移動｜藍球 +1　金球 +3　紅球 -2", 400, 158);

  // 生成飛球；分別從上方、左側及右側進入場地
  if (millis() - ballLastSpawnTime >= ballSpawnInterval) {
    spawnFlyingBall();
    ballLastSpawnTime = millis();
  }

  updateBallGameHusky();
  updateAndDrawFlyingBalls();
  drawBallGameHusky();

  // 返回選單
  noStroke();
  fill(65, 119, 173, 235);
  rect(675, 18, 105, 40, 12);
  fill(255);
  textSize(14);
  text("返回選單", 727, 38);

  // 時間結束
  if (currentScreen == SCREEN_BALL_GAME && remainingTime <= 0) {
    finishBallGame();
  }
}


// =====================================
// 產生從不同方向飛來的球
// =====================================

void spawnFlyingBall() {

  float startX;
  float startY;
  float targetX = random(130, 670);
  float targetY = 455;

  int side = int(random(3));

  if (side == 0) {
    startX = random(90, 710);
    startY = 175;
  }
  else if (side == 1) {
    startX = 65;
    startY = random(205, 390);
  }
  else {
    startX = 735;
    startY = random(205, 390);
  }

  float dx = targetX - startX;
  float dy = targetY - startY;
  float distance = max(1, sqrt(dx * dx + dy * dy));

  int elapsed = (millis() - ballGameStartTime) / 1000;
  float stageSpeed = 0;

  if (elapsed >= 40) stageSpeed = 120;
  else if (elapsed >= 20) stageSpeed = 55;

  float speed = min(570, ballBaseSpeed + stageSpeed + ballScore * 3);
  float vx = dx / distance * speed;
  float vy = dy / distance * speed;

  // 球種機率：普通球最多、金色獎勵球較少、紅色扣分球逐步增加
  float roll = random(1);
  int ballType;

  if (roll < 0.62) {
    ballType = 0;  // 藍色普通球：+1
  }
  else if (roll < 0.82) {
    ballType = 1;  // 金色獎勵球：+3
  }
  else {
    ballType = 2;  // 紅色扣分球：-2
  }

  flyingBalls.add(new FlyingBall(startX, startY, vx, vy, ballType));

  // 依時間階段加快生成速度
  if (elapsed >= 40) ballSpawnInterval = 520;
  else if (elapsed >= 20) ballSpawnInterval = 700;
  else ballSpawnInterval = 950;

  ballSpawnInterval = max(420, ballSpawnInterval - ballScore * 4);
  ballBaseSpeed = min(380, 220 + elapsed * 2.5);
}


// =====================================
// 更新小哈移動
// =====================================

void updateBallGameHusky() {

  float direction = 0;

  if (gameMoveDirection.equals("MOVE_LEFT")) direction = -1;
  else if (gameMoveDirection.equals("MOVE_RIGHT")) direction = 1;

  if (keyboardLeft) direction = -1;
  if (keyboardRight) direction = 1;

  gameHuskyX += direction * gameMoveSpeed * deltaSeconds;
  gameHuskyX = constrain(gameHuskyX, 105, 695);
}


// =====================================
// 更新飛球及接球判定
// =====================================

void updateAndDrawFlyingBalls() {

  for (int i = flyingBalls.size() - 1; i >= 0; i--) {

    FlyingBall b = flyingBalls.get(i);

    b.x += b.vx * deltaSeconds;
    b.y += b.vy * deltaSeconds;

    drawFlyingBall(b.x, b.y, b.radius, b.ballType);

    float dx = b.x - gameHuskyX;
    float dy = b.y - (gameHuskyY - 18);
    float distance = sqrt(dx * dx + dy * dy);

    if (distance < 67) {

      if (b.ballType == 0) {
        ballScore += 1;
        println("接到藍色普通球！+1");
      }
      else if (b.ballType == 1) {
        ballScore += 3;
        println("接到金色獎勵球！+3");
      }
      else {
        ballScore -= 2;
        ballMissCount++;  // 記錄碰到扣分球的次數
        println("接到紅色扣分球！-2");
      }

      flyingBalls.remove(i);
      continue;
    }

    if (b.y > 545 || b.x < 35 || b.x > 765) {
      // 漏掉任何球都會記錄，但不直接扣分
      ballMissCount++;
      flyingBalls.remove(i);
    }
  }
}


// =====================================
// 繪製飛球
// =====================================

void drawFlyingBall(float x, float y, float r, int ballType) {

  noStroke();

  fill(35, 55, 85, 55);
  ellipse(x + 3, y + 5, r * 2.1, r * 2.1);

  if (ballType == 0) {
    fill(65, 155, 235);       // 藍色普通球
  }
  else if (ballType == 1) {
    fill(250, 195, 55);       // 金色獎勵球
  }
  else {
    fill(225, 85, 90);        // 紅色扣分球
  }

  ellipse(x, y, r * 2, r * 2);

  fill(255, 255, 255, 190);
  ellipse(x - r * 0.25, y - r * 0.28, r * 0.72, r * 0.72);

  noFill();
  stroke(255, 255, 255, 210);
  strokeWeight(2);
  ellipse(x, y, r * 2 - 3, r * 2 - 3);
  noStroke();

  // 球面標示分數，讓玩家更容易辨認
  fill(255);
  textFont(boldFont);
  textAlign(CENTER, CENTER);
  textSize(13);

  if (ballType == 0) text("+1", x, y + 1);
  else if (ballType == 1) text("+3", x, y + 1);
  else text("-2", x, y + 1);

  textFont(uiFont);
}


// =====================================
// 繪製接球中的小哈
// =====================================

void drawBallGameHusky() {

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
// 接球遊戲：結束及結果畫面
// =====================================

void finishBallGame() {

  if (ballGameFinished) return;

  ballGameFinished = true;
  currentScreen = SCREEN_BALL_RESULT;

  gameMoveDirection = "IDLE";
  keyboardLeft = false;
  keyboardRight = false;

  println("接球遊戲結束，接到球：" + ballScore + "，漏接：" + ballMissCount);

  // 彩球接球挑戰：分數達到 50 分（含）以上才獲得 10 金幣
  if (ballScore >= 50) {
    awardGameCoins("彩球接球挑戰");
    println("達標獎勵：+10 金幣！");
  } else {
    println("未達 50 分，這次不獲得金幣。");
  }
}


void drawBallGameResult() {

  drawGameCenterBackground();
  drawSparkles();

  noStroke();
  fill(255, 255, 255, 238);
  rect(120, 75, 560, 440, 28);

  textFont(boldFont);
  textAlign(CENTER, CENTER);
  fill(40, 95, 145);
  textSize(32);
  text("遊戲結束！", 400, 135);

  textFont(uiFont);
  fill(75, 85, 100);
  textSize(18);
  text("本次挑戰總分", 400, 205);

  textFont(boldFont);
  fill(225, 153, 65);
  textSize(58);
  text(str(ballScore), 400, 275);

  textFont(uiFont);
  fill(65, 95, 130);
  textSize(18);
  text("分", 400, 315);
  text("漏接／紅球：" + ballMissCount + " 次", 400, 355);
  text("60 秒彩球挑戰完成！", 400, 390);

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
// 接球遊戲飛球資料類別
// =====================================

class FlyingBall {

  float x;
  float y;
  float vx;
  float vy;
  float radius = 22;
  int ballType;  // 0=藍色普通球、1=金色獎勵球、2=紅色扣分球

  FlyingBall(float startX, float startY, float speedX, float speedY, int type) {
    x = startX;
    y = startY;
    vx = speedX;
    vy = speedY;
    ballType = type;
  }
}


// =====================================
// 鍵盤測試控制
// =====================================

void keyPressed() {

  if (currentScreen == SCREEN_MAZE_GAME) {
    if (keyCode == LEFT || key == 'a' || key == 'A') mazeMoveDirection = "MOVE_LEFT";
    else if (keyCode == RIGHT || key == 'd' || key == 'D') mazeMoveDirection = "MOVE_RIGHT";
    else if (keyCode == UP || key == 'w' || key == 'W') mazeMoveDirection = "MOVE_UP";
    else if (keyCode == DOWN || key == 's' || key == 'S') mazeMoveDirection = "MOVE_DOWN";
    return;
  }

  if (currentScreen == SCREEN_BONE_GAME || currentScreen == SCREEN_BALL_GAME) {
    if (keyCode == LEFT || key == 'a' || key == 'A') keyboardLeft = true;
    if (keyCode == RIGHT || key == 'd' || key == 'D') keyboardRight = true;
  }
}

void keyReleased() {

  if (currentScreen == SCREEN_MAZE_GAME) {
    if (keyCode == LEFT || keyCode == RIGHT || keyCode == UP || keyCode == DOWN ||
        key == 'a' || key == 'A' || key == 'd' || key == 'D' ||
        key == 'w' || key == 'W' || key == 's' || key == 'S') {
      mazeMoveDirection = "IDLE";
    }
    return;
  }

  if (currentScreen == SCREEN_BONE_GAME || currentScreen == SCREEN_BALL_GAME) {
    if (keyCode == LEFT || key == 'a' || key == 'A') keyboardLeft = false;
    if (keyCode == RIGHT || key == 'd' || key == 'D') keyboardRight = false;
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
    else if (mx >= 28 && mx <= 114 && my >= 155 && my <= 241) {
      currentScreen = SCREEN_SHOP;
    }
    else if (mx >= 28 && mx <= 114 && my >= 260 && my <= 346) {
      currentScreen = SCREEN_GAME_RULES;
    }
  }

  else if (currentScreen == SCREEN_SHOP) {
    handlePetShopClick(mx, my);
  }

  else if (currentScreen == SCREEN_GAME_RULES) {
    if (mx >= 285 && mx <= 515 && my >= 510 && my <= 555) {
      currentScreen = SCREEN_HOME;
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
      startBallGame();
    }

    else if (
      mx >= 415 && mx <= 745 &&
      my >= 355 && my <= 480
    ) {
      startMazeGame();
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

  else if (currentScreen == SCREEN_BALL_GAME) {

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

  else if (currentScreen == SCREEN_BALL_RESULT) {

    if (
      mx >= 205 && mx <= 390 &&
      my >= 455 && my <= 500
    ) {
      startBallGame();
    }
    else if (
      mx >= 410 && mx <= 595 &&
      my >= 455 && my <= 500
    ) {
      currentScreen = SCREEN_GAME_MENU;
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

  else if (currentScreen == SCREEN_MAZE_GAME) {

    if (
      mx >= 675 && mx <= 780 &&
      my >= 18 && my <= 58
    ) {
      currentScreen = SCREEN_GAME_MENU;
      mazeMoveDirection = "IDLE";
      keyboardLeft = false;
      keyboardRight = false;
    }
  }

  else if (currentScreen == SCREEN_MAZE_RESULT) {

    if (
      mx >= 205 && mx <= 390 &&
      my >= 455 && my <= 500
    ) {
      startMazeGame();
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
  memoryCoinAwarded = false;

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
            if (!memoryCoinAwarded) {
              memoryCoinAwarded = true;
              awardGameCoins("記憶翻牌");
            }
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
// 迷宮尋寶：開始遊戲
// =====================================

void startMazeGame() {

  currentScreen = SCREEN_MAZE_GAME;
  mazeHuskyCol = 1;
  mazeHuskyRow = 1;
  mazeBoneCount = 0;
  mazeSteps = 0;
  mazeFinished = false;
  mazeWon = false;
  mazeMoveDirection = "IDLE";
  mazeLastMoveTime = millis();
  mazeStartTime = millis();
  mazePenaltySeconds = 0;
  mazeLives = 3;
  mazeInvulnerableUntil = 0;

  for (int i = 0; i < mazeBoneCollected.length; i++) {
    mazeBoneCollected[i] = false;
  }

  keyboardLeft = false;
  keyboardRight = false;
  println("迷宮尋寶開始！限時 60 秒，收集 3 根骨頭並避開陷阱！");
}


// =====================================
// 迷宮尋寶：遊戲畫面
// =====================================

void drawMazeGame() {

  drawGameCenterBackground();
  drawSparkles();

  noStroke();
  fill(15, 35, 75, 145);
  rect(35, 75, 730, 475, 24);

  fill(255, 255, 255, 245);
  rect(45, 85, 710, 455, 20);

  textFont(boldFont);
  textAlign(CENTER, CENTER);
  fill(45, 80, 120);
  textSize(27);
  text("迷宮尋寶", 400, 42);

  int remainingSeconds = getMazeRemainingSeconds();
  if (remainingSeconds <= 0) {
    finishMazeGame(false);
    return;
  }

  noStroke();
  fill(229, 241, 251);
  rect(70, 100, 190, 42, 13);
  rect(305, 100, 190, 42, 13);

  textFont(uiFont);
  textSize(16);
  fill(55, 85, 120);
  text("骨頭：" + mazeBoneCount + " / 3", 165, 121);
  if (remainingSeconds <= 15) fill(210, 65, 65);
  text("時間：" + remainingSeconds + " 秒", 400, 121);
  fill(55, 85, 120);
  text("生命：" + mazeLives, 635, 121);

  fill(65, 119, 173, 235);
  rect(675, 18, 105, 40, 12);
  fill(255);
  textSize(14);
  text("返回選單", 727, 38);

  fill(80, 100, 125);
  textSize(13);
  text("收集 3 根骨頭並抵達出口！紅色陷阱數量增加，注意亮起時機", 400, 158);

  updateMazeMovement();

  for (int row = 0; row < MAZE_ROWS; row++) {
    for (int col = 0; col < MAZE_COLS; col++) {
      float x = MAZE_ORIGIN_X + col * MAZE_CELL_SIZE;
      float y = MAZE_ORIGIN_Y + row * MAZE_CELL_SIZE;
      char tile = mazeLayout[row].charAt(col);

      if (tile == '#') {
        noStroke();
        fill(76, 101, 137);
        rect(x + 1, y + 1, MAZE_CELL_SIZE - 2, MAZE_CELL_SIZE - 2, 5);
        fill(120, 148, 177, 100);
        rect(x + 5, y + 5, MAZE_CELL_SIZE - 10, 5, 3);
      }
      else {
        noStroke();
        fill(239, 247, 251);
        rect(x + 1, y + 1, MAZE_CELL_SIZE - 2, MAZE_CELL_SIZE - 2, 5);
        if (tile == 'T') {
          boolean trapActive = isMazeTrapActive(col, row);
          fill(trapActive ? color(235, 95, 95) : color(190, 195, 205));
          ellipse(x + MAZE_CELL_SIZE/2, y + MAZE_CELL_SIZE/2, 22, 22);
          fill(255);
          textFont(boldFont);
          textAlign(CENTER, CENTER);
          textSize(15);
          text(trapActive ? "!" : "·", x + MAZE_CELL_SIZE/2, y + MAZE_CELL_SIZE/2 - 1);
        }
      }
    }
  }

  for (int i = 0; i < mazeBonePositions.length; i++) {
    if (!mazeBoneCollected[i]) {
      int col = mazeBonePositions[i][0];
      int row = mazeBonePositions[i][1];
      drawMazeBone(
        MAZE_ORIGIN_X + col * MAZE_CELL_SIZE + MAZE_CELL_SIZE/2,
        MAZE_ORIGIN_Y + row * MAZE_CELL_SIZE + MAZE_CELL_SIZE/2
      );
    }
  }

  float exitX = MAZE_ORIGIN_X + 13 * MAZE_CELL_SIZE + MAZE_CELL_SIZE/2;
  float exitY = MAZE_ORIGIN_Y + 9 * MAZE_CELL_SIZE + MAZE_CELL_SIZE/2;
  noStroke();
  if (mazeBoneCount >= 3) fill(91, 190, 135);
  else fill(185, 190, 198);
  rect(exitX - 12, exitY - 13, 24, 26, 5);
  fill(255);
  textFont(boldFont);
  textSize(mazeBoneCount >= 3 ? 15 : 12);
  text(mazeBoneCount >= 3 ? "★" : "鎖", exitX, exitY);

  drawMazeHusky(
    MAZE_ORIGIN_X + mazeHuskyCol * MAZE_CELL_SIZE + MAZE_CELL_SIZE/2,
    MAZE_ORIGIN_Y + mazeHuskyRow * MAZE_CELL_SIZE + MAZE_CELL_SIZE/2
  );

}


// =====================================
// 迷宮移動與碰撞
// =====================================

int getMazeRemainingSeconds() {
  int elapsed = (millis() - mazeStartTime) / 1000;
  return max(0, MAZE_GAME_DURATION - elapsed - mazePenaltySeconds);
}

boolean isMazeTrapActive(int col, int row) {
  int phase = (millis() / MAZE_TRAP_CYCLE_MS + col * 3 + row * 5) % 2;
  return phase == 0;
}

void updateMazeMovement() {

  if (mazeFinished || mazeMoveDirection.equals("IDLE")) return;
  if (millis() - mazeLastMoveTime < MAZE_MOVE_INTERVAL) return;

  int nextCol = mazeHuskyCol;
  int nextRow = mazeHuskyRow;

  if (mazeMoveDirection.equals("MOVE_LEFT")) nextCol--;
  else if (mazeMoveDirection.equals("MOVE_RIGHT")) nextCol++;
  else if (mazeMoveDirection.equals("MOVE_UP")) nextRow--;
  else if (mazeMoveDirection.equals("MOVE_DOWN")) nextRow++;

  mazeLastMoveTime = millis();

  if (nextCol < 0 || nextCol >= MAZE_COLS ||
      nextRow < 0 || nextRow >= MAZE_ROWS) return;
  if (mazeLayout[nextRow].charAt(nextCol) == '#') return;

  mazeHuskyCol = nextCol;
  mazeHuskyRow = nextRow;
  mazeSteps++;

  for (int i = 0; i < mazeBonePositions.length; i++) {
    if (!mazeBoneCollected[i] &&
        mazeHuskyCol == mazeBonePositions[i][0] &&
        mazeHuskyRow == mazeBonePositions[i][1]) {
      mazeBoneCollected[i] = true;
      mazeBoneCount++;
      println("找到骨頭！目前收集：" + mazeBoneCount + " / 3");
    }
  }

  // 踩到亮起的陷阱：扣一條生命、扣 8 秒並送回起點
  if (mazeLayout[mazeHuskyRow].charAt(mazeHuskyCol) == 'T' &&
      isMazeTrapActive(mazeHuskyCol, mazeHuskyRow) &&
      millis() >= mazeInvulnerableUntil) {
    mazeLives--;
    mazePenaltySeconds += 8;
    mazeHuskyCol = 1;
    mazeHuskyRow = 1;
    mazeInvulnerableUntil = millis() + 1500;
    mazeMoveDirection = "IDLE";
    println("踩到陷阱！生命 -1、時間 -8 秒，剩餘生命：" + mazeLives);
    if (mazeLives <= 0 || getMazeRemainingSeconds() <= 0) {
      finishMazeGame(false);
      return;
    }
  }

  if (mazeHuskyCol == 13 && mazeHuskyRow == 9) {
    if (mazeBoneCount >= 3) {
      mazeFinished = true;
      mazeWon = true;
      finishMazeGame(true);
    }
    else {
      println("出口還沒開啟！還需要 " + (3 - mazeBoneCount) + " 根骨頭。");
    }
  }
}

void drawMazeBone(float x, float y) {

  pushMatrix();
  translate(x, y);
  rotate(-0.55);
  noStroke();
  fill(255, 202, 105);
  rect(-8, -4, 16, 8, 4);
  ellipse(-8, -4, 8, 8);
  ellipse(-8, 4, 8, 8);
  ellipse(8, -4, 8, 8);
  ellipse(8, 4, 8, 8);
  popMatrix();
}


void drawMazeHusky(float x, float y) {

  noStroke();
  fill(55, 70, 91);
  triangle(x - 11, y - 5, x - 9, y - 16, x - 2, y - 9);
  triangle(x + 11, y - 5, x + 9, y - 16, x + 2, y - 9);
  fill(75, 91, 112);
  ellipse(x, y, 25, 24);
  fill(255);
  ellipse(x, y + 3, 17, 15);
  fill(35, 45, 60);
  ellipse(x - 5, y - 2, 3, 4);
  ellipse(x + 5, y - 2, 3, 4);
  ellipse(x, y + 4, 4, 3);
  fill(245, 155, 165, 170);
  ellipse(x - 9, y + 5, 4, 3);
  ellipse(x + 9, y + 5, 4, 3);
}


// =====================================
// 迷宮尋寶：結算畫面
// =====================================

void finishMazeGame(boolean won) {

  currentScreen = SCREEN_MAZE_RESULT;
  mazeFinished = true;
  mazeWon = won;
  mazeMoveDirection = "IDLE";
  keyboardLeft = false;
  keyboardRight = false;
  println(won ? "迷宮尋寶成功！" : "迷宮尋寶結束。");
  if (won && !mazeCoinAwarded) {
    mazeCoinAwarded = true;
    awardGameCoins("迷宮尋寶");
  }
}


void drawMazeResult() {

  drawGameCenterBackground();
  drawSparkles();

  noStroke();
  fill(255, 255, 255, 240);
  rect(120, 75, 560, 440, 28);

  textFont(boldFont);
  textAlign(CENTER, CENTER);
  fill(mazeWon ? color(55, 125, 105) : color(190, 75, 75));
  textSize(34);
  text(mazeWon ? "尋寶成功！" : "挑戰失敗！", 400, 145);

  textFont(uiFont);
  fill(75, 90, 110);
  textSize(18);
  if (mazeWon) text("小哈找到所有骨頭，順利抵達出口！", 400, 205);
  else text(mazeLives <= 0 ? "生命用完了，再試一次吧！" : "時間到了，再試一次吧！", 400, 205);

  drawMazeHusky(400, 285);
  fill(235, 174, 75);
  textSize(24);
  text(mazeWon ? "★   ★   ★" : "✦   ✦   ✦", 400, 340);

  fill(65, 95, 130);
  textSize(19);
  text("收集骨頭：" + mazeBoneCount + " / 3", 400, 380);
  text("移動步數：" + mazeSteps, 400, 412);
  text("剩餘生命：" + mazeLives + "  ｜   時間：" + getMazeRemainingSeconds() + " 秒", 400, 438);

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

    if (currentScreen == SCREEN_MAZE_GAME) {
      if (command.equals("MOVE_LEFT") || command.equals("MOVE_RIGHT") ||
          command.equals("MOVE_UP") || command.equals("MOVE_DOWN") ||
          command.equals("IDLE")) {
        mazeMoveDirection = command;
      }
    }

    else if (currentScreen == SCREEN_BONE_GAME ||
        currentScreen == SCREEN_BALL_GAME) {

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

void awardGameCoins(String gameName) {
  playerCoins += 10;
  playerCoins = max(0, playerCoins);
  println(gameName + "成功通關！獲得 10 金幣，目前金幣：" + playerCoins);
  savePetData();
}


// =====================================
// 穩定的個人存檔位置（不依賴 Sketch 被移動到哪個資料夾）
// =====================================

String getPetSavePath() {
  String userHome = System.getProperty("user.home");
  File saveFolder = new File(userHome, "HuskyPetSave");
  if (!saveFolder.exists()) saveFolder.mkdirs();
  return new File(saveFolder, "petData.txt").getAbsolutePath();
}

// 金幣及商店使用獨立檔案保存，避免寵物數值存檔影響經濟資料
String getEconomySavePath() {
  String userHome = System.getProperty("user.home");
  File saveFolder = new File(userHome, "HuskyPetSave");
  if (!saveFolder.exists()) saveFolder.mkdirs();
  return new File(saveFolder, "economyData.txt").getAbsolutePath();
}

String encodeShopItemPositions() {
  String result="";
  for(int i=0;i<SHOP_ITEM_COUNT;i++) { if(i>0) result+=";"; result+=nf(shopItemPlaceX[i],1,1)+":"+nf(shopItemPlaceY[i],1,1); }
  return result;
}

void loadShopItemPositions(String encoded) {
  String[] entries=split(encoded,';');
  for(int i=0;i<SHOP_ITEM_COUNT && i<entries.length;i++) {
    String[] xy=split(entries[i],':');
    if(xy.length==2) { try { shopItemPlaceX[i]=Float.parseFloat(xy[0]); shopItemPlaceY[i]=Float.parseFloat(xy[1]); } catch(Exception e) { shopItemPlaceX[i]=-1; shopItemPlaceY[i]=-1; } }
  }
}

void saveEconomyData() {
  String savePath = getEconomySavePath();
  String[] data = {
    "HUSKYPET_ECONOMY_V1",
    str(max(0, playerCoins)),
    encodeShopOwnedItems(),
    str(equippedShopItem),
    encodeShopItemPositions()
  };

  try {
    saveStrings(savePath, data);
    String[] verify = loadStrings(savePath);
    if (verify != null && verify.length >= 4
      && verify[0].equals("HUSKYPET_ECONOMY_V1")
      && Integer.parseInt(verify[1].trim()) == max(0, playerCoins)
      && verify[2].trim().equals(encodeShopOwnedItems())
      && Integer.parseInt(verify[3].trim()) == equippedShopItem) {
      println("【金幣/服裝存檔確認成功】金幣：" + playerCoins
        + "；已購商品：" + encodeShopOwnedItems()
        + "；裝備索引：" + equippedShopItem);
      println("經濟資料存檔位置：" + new File(savePath).getAbsolutePath());
    } else {
      println("【金幣/服裝存檔驗證失敗】" + savePath);
    }
  }
  catch (Exception e) {
    println("【金幣/服裝存檔失敗】" + e.getMessage());
    e.printStackTrace();
  }
}

void loadEconomyData() {
  String savePath = getEconomySavePath();
  File saveFile = new File(savePath);

  if (!saveFile.exists()) {
    // 舊版 petData.txt 若含金幣/商店資料，先相容搬移；否則初始金幣為 0
    String oldPath = getPetSavePath();
    String[] oldData = loadStrings(oldPath);
    if (oldData != null && oldData.length >= 6) {
      try {
        int coinsFromOld = max(0, Integer.parseInt(oldData[5].trim()));
        boolean[] ownedFromOld = new boolean[SHOP_ITEM_COUNT];
        int equippedFromOld = -1;

        if (oldData.length >= 7) {
          String[] flags = split(oldData[6].trim(), ',');
          for (int i = 0; i < SHOP_ITEM_COUNT; i++) {
            ownedFromOld[i] = i < flags.length && flags[i].trim().equals("1");
          }
        }
        if (oldData.length >= 8) {
          equippedFromOld = Integer.parseInt(oldData[7].trim());
          if (equippedFromOld < -1 || equippedFromOld >= SHOP_ITEM_COUNT
            || (equippedFromOld >= 0 && !ownedFromOld[equippedFromOld])) {
            equippedFromOld = -1;
          }
        }

        playerCoins = coinsFromOld;
        for (int i = 0; i < SHOP_ITEM_COUNT; i++) shopItemOwned[i] = ownedFromOld[i];
        equippedShopItem = equippedFromOld;
        println("【已從舊版存檔匯入金幣與服裝資料】");
        saveEconomyData();
        return;
      }
      catch (Exception e) {
        println("舊版經濟資料無法解析，保留初始金幣/商店狀態。原因：" + e.getMessage());
      }
    }

    // 第一次啟動，只有經濟檔案不存在才建立預設資料
    playerCoins = 0;
    for (int i = 0; i < SHOP_ITEM_COUNT; i++) shopItemOwned[i] = false;
    equippedShopItem = -1;
    saveEconomyData();
    println("【首次建立經濟資料】金幣 0，存檔位置：" + savePath);
    return;
  }

  try {
    String[] data = loadStrings(savePath);
    if (data == null || data.length < 4 || !data[0].trim().equals("HUSKYPET_ECONOMY_V1")) {
      throw new RuntimeException("經濟資料檔格式不正確，檔案保留不覆寫。");
    }

    int loadedCoins = max(0, Integer.parseInt(data[1].trim()));
    String[] flags = split(data[2].trim(), ',');
    if (flags.length < SHOP_ITEM_COUNT) {
      throw new RuntimeException("服裝購買清單資料不足，檔案保留不覆寫。");
    }

    boolean[] loadedOwned = new boolean[SHOP_ITEM_COUNT];
    for (int i = 0; i < SHOP_ITEM_COUNT; i++) {
      String flag = flags[i].trim();
      if (!flag.equals("0") && !flag.equals("1")) {
        throw new RuntimeException("服裝旗標資料錯誤，索引：" + i);
      }
      loadedOwned[i] = flag.equals("1");
    }

    int loadedEquipped = Integer.parseInt(data[3].trim());
    if (loadedEquipped < -1 || loadedEquipped >= SHOP_ITEM_COUNT
      || (loadedEquipped >= 0 && !loadedOwned[loadedEquipped])) {
      throw new RuntimeException("裝備索引錯誤，檔案保留不覆寫。");
    }

    playerCoins = loadedCoins;
    for (int i = 0; i < SHOP_ITEM_COUNT; i++) shopItemOwned[i] = loadedOwned[i];
    equippedShopItem = loadedEquipped;
    if (data.length >= 5) loadShopItemPositions(data[4].trim());

    println("【經濟資料讀取成功】金幣：" + playerCoins
      + "；已購商品：" + encodeShopOwnedItems()
      + "；裝備索引：" + equippedShopItem);
    println("經濟資料讀取位置：" + new File(savePath).getAbsolutePath());
  }
  catch (Exception e) {
    // 嚴禁讀取失敗時重設或覆蓋金幣服裝檔
    println("【經濟資料讀取失敗】未將金幣或服裝歸零，也未覆寫原檔。");
    println("檔案位置：" + savePath + "；原因：" + e.getMessage());
    e.printStackTrace();
  }
}

void savePetData() {
  String[] data = {
    str(hunger),
    str(mood),
    str(energy),
    str(lastHungerTime),
    str(lastMoodTime)
  };

  String savePath = getPetSavePath();
  try {
    saveStrings(savePath, data);
    File savedFile = new File(savePath);
    if (savedFile.exists() && savedFile.length() > 0) {
      println("【寵物數值存檔成功】飢餓：" + hunger
        + "；心情：" + mood + "；體力：" + energy);
    } else {
      println("【寵物數值存檔警告】未成功寫入：" + savePath);
    }
  }
  catch (Exception e) {
    println("【寵物數值存檔失敗】" + e.getMessage());
    e.printStackTrace();
  }

  // 經濟資料獨立保存，寵物數值的讀寫不會將金幣或服裝重置
  saveEconomyData();
}

void loadPetData() {
  String savePath = getPetSavePath();
  String[] data = null;

  try {
    data = loadStrings(savePath);
  }
  catch (Exception e) {
    println("寵物數值讀取錯誤：" + e.getMessage());
  }

  if (data != null && data.length >= 5) {
    try {
      // 只讀取寵物三項數值與時間；預設值仍為程式原本設定的 30
      int loadedHunger = constrain(Integer.parseInt(data[0].trim()), 0, 100);
      int loadedMood = constrain(Integer.parseInt(data[1].trim()), 0, 100);
      int loadedEnergy = constrain(Integer.parseInt(data[2].trim()), 0, 100);
      long loadedLastHunger = Long.parseLong(data[3].trim());
      long loadedLastMood = Long.parseLong(data[4].trim());

      hunger = loadedHunger;
      mood = loadedMood;
      energy = loadedEnergy;
      lastHungerTime = loadedLastHunger;
      lastMoodTime = loadedLastMood;

      println("【寵物數值讀取成功】飢餓：" + hunger
        + "；心情：" + mood + "；體力：" + energy);
      updatePetStats();
    }
    catch (Exception e) {
      // 不把寵物數值強制改成任何其他值，原本全域初始化 30 仍保留
      println("【寵物數值讀取失敗】保留程式初始數值（30/30/30）。原因：" + e.getMessage());
      long now = System.currentTimeMillis();
      lastHungerTime = now;
      lastMoodTime = now;
    }
  } else {
    // 無寵物數值檔時維持全域初始的 30/30/30，不做 resetPetData
    println("尚無寵物數值存檔，維持初始值 30/30/30。");
    long now = System.currentTimeMillis();
    lastHungerTime = now;
    lastMoodTime = now;
  }

  // 獨立載入金幣與服裝，這是跨次啟動保存的核心
  loadEconomyData();
}

void dispose() {
  savePetData();
  super.dispose();
}

String encodeShopOwnedItems() {
  String result = "";
  for (int i = 0; i < SHOP_ITEM_COUNT; i++) {
    if (i > 0) result += ",";
    result += shopItemOwned[i] ? "1" : "0";
  }
  return result;
}

void decodeShopOwnedItems(String encoded) {
  String[] values = split(encoded, ',');
  for (int i = 0; i < SHOP_ITEM_COUNT; i++) {
    shopItemOwned[i] = i < values.length && values[i].trim().equals("1");
  }
}

void resetPetData() {
  // 保留使用者要求的初始狀態：三項數值為 30
  hunger = 30;
  mood = 30;
  energy = 30;

  long now = System.currentTimeMillis();
  lastHungerTime = now;
  lastMoodTime = now;

  // 不重設 playerCoins、shopItemOwned 或 equippedShopItem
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


// =====================================
// 背景音樂：整個程式持續循環播放
// 請將音樂檔放在 sketch 的 data 資料夾，並命名為 background.wav
// =====================================

void startBackgroundMusic() {
  try {
    File musicFile = new File(dataPath("background.wav"));

    println("正在載入背景音樂：" + musicFile.getAbsolutePath());

    if (!musicFile.exists()) {
      println("找不到背景音樂！請確認 data/background.wav 是否存在。");
      return;
    }

    // 使用 16-bit PCM WAV，避免 Java Sound 無法轉換 24-bit 音訊格式
    AudioInputStream musicStream =
      AudioSystem.getAudioInputStream(musicFile);

    AudioFormat format = musicStream.getFormat();
    println("音樂格式：" + format);

    backgroundMusic = AudioSystem.getClip();
    backgroundMusic.open(musicStream);
    musicStream.close();

    backgroundMusic.loop(Clip.LOOP_CONTINUOUSLY);
    backgroundMusic.start();

    println("背景音樂已成功啟動，正在循環播放。");
  }
  catch (Exception e) {
    println("背景音樂播放失敗：" + e.toString());
    e.printStackTrace();
  }
}// =====================================
// 遊戲規則頁面
// =====================================

void drawGameRulesScreen() {
  drawGameCenterBackground();
  drawSparkles();

  noStroke();
  fill(255, 255, 255, 235);
  rect(45, 45, 710, 510, 24);

  textFont(boldFont);
  textAlign(CENTER, CENTER);
  fill(75, 65, 105);
  textSize(27);
  text("小哈的遊戲規則", 400, 78);

  // 基本規則
  fill(232, 244, 253);
  rect(75, 105, 650, 78, 15);
  textFont(uiFont);
  textAlign(LEFT, CENTER);
  fill(55, 85, 120);
  textSize(15);
  text("遊戲基本規則", 95, 125);
  textSize(13);
  text("• 玩家可選擇不同小遊戲挑戰，依各遊戲規則獲得金幣。", 95, 147);
  text("• 金幣可用於寵物商店購買裝扮；已購買物品收納於專屬衣櫃。", 95, 166);
  text("• 請記得照顧小哈的飢餓值、心情值與體力值。", 95, 178);

  // 四款遊戲規則分區
  fill(248, 244, 255);
  rect(75, 195, 315, 125, 15);
  rect(410, 195, 315, 125, 15);
  rect(75, 332, 315, 125, 15);
  rect(410, 332, 315, 125, 15);

  textAlign(LEFT, CENTER);
  textFont(boldFont);
  textSize(16);
  fill(90, 75, 115);
  // 顯示各小遊戲原始縮圖，取代可能因字型缺失而變成方框的 Emoji
  imageMode(CORNER);
  if (boneGameImg != null) image(boneGameImg, 92, 202, 38, 32);
  if (memoryGameImg != null) image(memoryGameImg, 427, 202, 38, 32);
  if (ballGameImg != null) image(ballGameImg, 92, 339, 38, 32);
  if (mazeGameImg != null) image(mazeGameImg, 427, 339, 38, 32);

  text("1. Bone Catch（骨頭接接樂）", 136, 218);
  text("2. Memory Flip（記憶翻牌）", 471, 218);
  text("3. Color Ball Catch（彩球接接樂）", 136, 355);
  text("4. Maze Treasure Hunt（迷宮尋寶）", 471, 355);

  textFont(uiFont);
  textSize(13);
  fill(75, 90, 115);
  text("目標：接住掉落的骨頭。", 92, 245);
  text("操作：搖桿控制小哈移動。", 92, 267);
  text("注意：避免接到炸彈。", 92, 289);
  text("獎勵：成功完成可獲得 10 金幣。", 92, 307);

  text("目標：翻開卡片，找出相同圖案配對。", 427, 245);
  text("操作：點擊卡片進行翻牌。", 427, 267);
  text("獎勵：成功完成可獲得 10 金幣。", 427, 289);

  text("目標：控制角色接住彩球，提高分數。", 92, 382);
  text("操作：依遊戲指定方式移動角色。", 92, 404);
  text("獎勵：分數達到 50 分以上可獲得 10 金幣。", 92, 426);

  text("目標：在迷宮中尋找 3 個骨頭。", 427, 382);
  text("操作：使用方向鍵移動，避開紅色警告。", 427, 404);
  text("生命：每場遊戲有 3 次生命。", 427, 426);
  text("獎勵：成功完成可獲得 10 金幣。", 427, 446);

  // 金幣規則補充
  fill(255, 241, 205);
  rect(75, 465, 650, 32, 12);
  textAlign(CENTER, CENTER);
  textFont(uiFont);
  textSize(13);
  fill(115, 80, 25);
  text("金幣獎勵依遊戲條件發放；購買裝扮時依商品價格扣除金幣。", 400, 481);

  drawRulesReturnButton();
}

// 規則頁專用返回按鈕，避免 Processing 解析一般按鈕函式時出現識別問題
void drawRulesReturnButton() {
  float x = 285;
  float y = 510;
  float w = 230;
  float h = 45;
  boolean hovered = logicalMouseX() >= x && logicalMouseX() <= x + w && logicalMouseY() >= y && logicalMouseY() <= y + h;
  noStroke();
  if (hovered) fill(72, 126, 180);
  else fill(94, 151, 195);
  rect(x, y, w, h, 15);
  stroke(255, 255, 255, 100);
  strokeWeight(1);
  line(x + 18, y + 5, x + w - 18, y + 5);
  noStroke();
  fill(255);
  textFont(uiFont);
  textAlign(CENTER, CENTER);
  textSize(15);
  text("返回遊戲中心", x + w / 2, y + h / 2);
}
