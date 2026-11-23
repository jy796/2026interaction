
PImage husky;

String currentAction = "idle";

void setup() {
  size(800, 600);
  loadHuskyImage();
}

void draw() {
  background(220);

  imageMode(CENTER);
  image(husky, width/2, height/2, 350, 350);

  fill(40);
  textAlign(CENTER);
  textSize(20);
  text("Husky: " + currentAction, width/2, 50);

  textSize(14);
  text("1: Idle  2: Eat  3: Play", width/2, 540);
  text("4: Sleep  5: Howl  6: Move", width/2, 565);
}

void loadHuskyImage() {
  husky = loadImage(currentAction + ".png");

  if (husky == null) {
    println("圖片載入失敗：" + currentAction + ".png");
  }
}

void keyPressed() {
  if (key == '1') currentAction = "idle";
  if (key == '2') currentAction = "eat";
  if (key == '3') currentAction = "play";
  if (key == '4') currentAction = "sleep";
  if (key == '5') currentAction = "howl";
  if (key == '6') currentAction = "move";

  loadHuskyImage();
}
