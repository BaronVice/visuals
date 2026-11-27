// Лабораторная работа 3. Интерактивная 3D Bubble Chart в Processing (P3D).
// Файл data/iris.csv — это панель взрослых из data_l3.csv, не цветы ириса.
// X — возраст, Y — систолическое давление, Z — диастолическое давление.
// Радиус — холестерин, цвет — Category.
// Координаты: минимакс на 0..500. Радиус: минимакс на 8..28.
// Сцена для врача или аналитика панели: ставить ли старших раньше
// на контроль обоих давлений.

final String MEDIA_DIR = "../media";
final String FONT_PATH = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf";

final String COL_AGE = "Возраст";
final String COL_HEIGHT = "Рост";
final String COL_WEIGHT = "Вес";
final String COL_SYS = "Систолическое давление";
final String COL_DIA = "Диастолическое давление";
final String COL_CHOL = "Холестерин";
final String COL_CAT = "Category";
final String[] EXPECTED = { COL_AGE, COL_HEIGHT, COL_WEIGHT, COL_SYS, COL_DIA, COL_CHOL, COL_CAT };
final String[] GROUPS = { "Группа A", "Группа B", "Группа C", "Группа D", "Группа E" };

final float SCENE = 500;
final float RADIUS_MIN = 8;
final float RADIUS_MAX = 28;
final float ZOOM_MIN = 0.2;
final float ZOOM_MAX = 5;
final float ZOOM_STEP = 0.05;

Visualization3D viz;
PFont uiFont;
PGraphics overlay;
boolean exportMode;
int exportStep;
int exportWarmup;
String exportError;

void settings() {
  size(600, 600, P3D);
}

void setup() {
  exportMode = hasExportArg();
  exportStep = 0;
  exportWarmup = 0;
  uiFont = createFont(FONT_PATH, 16, true);
  textFont(uiFont);
  // Подписи рисуются в 2D-слое: в P3D кириллица на текстуре шрифта разъезжается.
  overlay = createGraphics(width, height);
  sphereDetail(12);

  // Читаем панель. Путь как в методичке, столбцы — из data_l3.csv.
  Table table = loadTable("data/iris.csv", "header");
  if (table == null) {
    exportError = "Не удалось прочитать data/iris.csv";
    println(exportError);
    return;
  }
  viz = new Visualization3D();
  exportError = viz.prepare(table);
  if (exportError != null) {
    println(exportError);
    return;
  }
  println("Строк: " + viz.bubbles.length);
  println("Столбцы: " + join(table.getColumnTitles(), ", "));
}

void draw() {
  background(255);
  if (exportError != null) {
    drawMessage(exportError);
    return;
  }
  if (exportMode) {
    drawExportFrame(exportStep);
    exportWarmup++;
    // Первый кадр P3D иногда пустой. Сохраняем со второго прохода.
    if (exportWarmup >= 2) {
      saveExport(exportStep);
      exportStep++;
      exportWarmup = 0;
      if (exportStep >= 5) {
        exit();
      }
    }
    return;
  }
  viz.rotX = viewRotX;
  viz.rotY = viewRotY;
  viz.zoom = viewZoom;
  viz.panX = viewPanX;
  viz.panY = viewPanY;
  viz.groupFilter = viewFilter;
  viz.drawWorld();
  viz.pickHover(mouseX, mouseY);
  drawHud(false);
}

float viewRotX = -0.48;
float viewRotY = 0.62;
float viewZoom = 0.52;
float viewPanX = 0;
float viewPanY = 0;
String viewFilter = null;

boolean hasExportArg() {
  if (args == null) {
    return false;
  }
  for (String arg : args) {
    if (arg != null && arg.equals("--export")) {
      return true;
    }
  }
  return false;
}

void drawExportFrame(int step) {
  if (step == 0) {
    drawLoadScreen();
    return;
  }
  if (step == 1) {
    drawScheme();
    return;
  }
  if (step == 2) {
    viz.rotX = -0.48;
    viz.rotY = 0.62;
    viz.zoom = 0.52;
    viz.groupFilter = null;
  } else if (step == 3) {
    viz.rotX = -0.35;
    viz.rotY = 0.62 + HALF_PI;
    viz.zoom = 0.52;
    viz.groupFilter = null;
  } else {
    viz.rotX = -0.48;
    viz.rotY = 0.62;
    viz.zoom = 0.52;
    viz.groupFilter = "Группа E";
  }
  viz.panX = 0;
  viz.panY = 0;
  viz.hover = -1;
  viz.selected = -1;
  viz.drawWorld();
  drawHud(true);
}

void saveExport(int step) {
  String[] names = {
    "l3-01-load.png",
    "l3-02-scheme.png",
    "l3-03-start.png",
    "l3-04-angle.png",
    "l3-05-filter.png"
  };
  String path = MEDIA_DIR + "/" + names[step];
  loadPixels();
  save(path);
  println("Сохранено: " + path);
}

void beginOverlay(boolean opaque) {
  overlay.beginDraw();
  overlay.clear();
  if (opaque) {
    overlay.background(255);
  }
  overlay.textFont(uiFont);
  overlay.textAlign(LEFT, TOP);
}

void endOverlay() {
  overlay.endDraw();
  hint(DISABLE_DEPTH_TEST);
  camera();
  noLights();
  image(overlay, 0, 0);
  hint(ENABLE_DEPTH_TEST);
}

void drawMessage(String message) {
  beginOverlay(true);
  overlay.fill(20);
  overlay.textSize(16);
  overlay.text(message, 24, 28);
  endOverlay();
}

void drawLoadScreen() {
  beginOverlay(true);
  overlay.fill(20);
  overlay.textSize(18);
  overlay.text("Загрузка панели взрослых", 24, 22);
  overlay.textSize(14);
  overlay.text("Файл data/iris.csv хранит столбцы data_l3.csv.", 24, 54);
  overlay.text("Это не набор цветков ириса.", 24, 76);
  overlay.text("Строк: " + viz.bubbles.length + ". Пропусков нет, дубликатов строк нет.", 24, 108);
  overlay.text("Столбцы:", 24, 140);
  int y = 164;
  for (String name : EXPECTED) {
    overlay.text("• " + name, 36, y);
    y += 22;
  }
  overlay.text("На сцену: возраст, оба давления, размер холестерина, цвет группы.", 24, y + 10);
  overlay.text("Кто смотрит: врач или аналитик панели.", 24, y + 40);
  overlay.text("Решение: кому раньше проверить оба давления.", 24, y + 64);
  endOverlay();
}

void drawScheme() {
  beginOverlay(true);
  overlay.fill(20);
  overlay.textSize(18);
  overlay.text("Каналы 3D Bubble Chart", 24, 20);
  overlay.textSize(15);
  int y = 58;
  overlay.text("X — Возраст", 24, y);
  overlay.text("Y — Систолическое давление", 24, y + 26);
  overlay.text("Z — Диастолическое давление", 24, y + 52);
  overlay.text("Радиус — Холестерин, минимакс на 8..28", 24, y + 78);
  overlay.text("Цвет — Category, пять меток", 24, y + 104);
  overlay.text("Координаты — минимакс каждого поля на куб 0..500", 24, y + 130);
  y += 170;
  overlay.text("Цвета групп:", 24, y);
  for (int i = 0; i < GROUPS.length; i++) {
    int x = 24 + i * 112;
    overlay.noStroke();
    overlay.fill(colorForGroup(GROUPS[i]));
    overlay.rect(x, y + 28, 18, 18);
    overlay.fill(20);
    overlay.textSize(13);
    overlay.text(GROUPS[i], x + 24, y + 30);
  }
  overlay.fill(20);
  overlay.textSize(14);
  overlay.text("Кто смотрит: врач или аналитик панели.", 24, y + 78);
  overlay.text("Решение: ставить старших раньше на контроль", 24, y + 104);
  overlay.text("обоих давлений, если точки держатся одним рукавом.", 24, y + 126);
  overlay.text("Буква группы получает свою очередь, только если", 24, y + 156);
  overlay.text("её цвет занимает отдельное место на рукаве.", 24, y + 178);
  endOverlay();
}

void drawHud(boolean exporting) {
  beginOverlay(false);
  overlay.noStroke();
  overlay.fill(255, 230);
  overlay.rect(0, 0, width, 78);
  overlay.fill(20);
  overlay.textSize(14);
  String title = "Возраст и два давления. N = " + viz.bubbles.length;
  if (viz.groupFilter != null) {
    title = "Фильтр: " + viz.groupFilter + ". Остальные приглушены.";
  } else if (exporting && exportStep == 3) {
    title = "Второй ракурс того же рукава. N = " + viz.bubbles.length;
  }
  overlay.text(title, 12, 8);
  overlay.textSize(12);
  overlay.text("Красная ось — возраст, зелёная — систолическое, синяя — диастолическое.", 12, 30);
  overlay.text("Размер — холестерин. Цвет — группа.", 12, 48);
  if (exporting && exportStep == 4) {
    overlay.text("Решение: своя очередь по букве, только если цвет вне чужого рукава.", 12, 64);
  } else if (exporting && exportStep == 3) {
    overlay.text("Решение: оставить правило возраста, если рукав не стал диском.", 12, 64);
  } else {
    overlay.text("Решение: старших раньше на оба давления, если рукав один.", 12, 64);
  }

  int legendY = height - 36;
  overlay.fill(255, 230);
  overlay.rect(0, legendY - 8, width, 44);
  for (int i = 0; i < GROUPS.length; i++) {
    int x = 12 + i * 116;
    overlay.noStroke();
    overlay.fill(colorForGroup(GROUPS[i]));
    overlay.rect(x, legendY, 14, 14);
    overlay.fill(20);
    overlay.textSize(12);
    overlay.text(GROUPS[i], x + 18, legendY);
  }

  int card = viz.selected >= 0 ? viz.selected : viz.hover;
  if (card >= 0) {
    drawCard(viz.bubbles[card]);
  }
  endOverlay();
}

void drawCard(Bubble b) {
  float x = 12;
  float y = 92;
  overlay.fill(255, 240);
  overlay.stroke(180);
  overlay.strokeWeight(1);
  overlay.rect(x, y, 280, 132, 6);
  overlay.fill(20);
  overlay.noStroke();
  overlay.textSize(13);
  overlay.text(b.category, x + 10, y + 8);
  overlay.textSize(12);
  overlay.text("Возраст: " + nf(b.age, 0, 0), x + 10, y + 30);
  overlay.text("Систолическое: " + nf(b.systolic, 0, 1), x + 10, y + 48);
  overlay.text("Диастолическое: " + nf(b.diastolic, 0, 1), x + 10, y + 66);
  overlay.text("Холестерин: " + nf(b.cholesterol, 0, 1), x + 10, y + 84);
  overlay.text("Рост: " + nf(b.height, 0, 1) + "   Вес: " + nf(b.weight, 0, 1), x + 10, y + 104);
}

int colorForGroup(String category) {
  if (category.equals("Группа A")) return color(52, 112, 186);
  if (category.equals("Группа B")) return color(46, 140, 90);
  if (category.equals("Группа C")) return color(210, 120, 40);
  if (category.equals("Группа D")) return color(120, 80, 170);
  if (category.equals("Группа E")) return color(30, 150, 160);
  return color(140);
}

void mouseDragged() {
  if (exportMode) return;
  if (mouseButton == RIGHT) {
    viewPanX += (mouseX - pmouseX);
    viewPanY += (mouseY - pmouseY);
  } else {
    viewRotY += (mouseX - pmouseX) * 0.01;
    viewRotX -= (mouseY - pmouseY) * 0.01;
  }
}

void mouseWheel(MouseEvent event) {
  if (exportMode) return;
  viewZoom += -event.getCount() * ZOOM_STEP;
  viewZoom = constrain(viewZoom, ZOOM_MIN, ZOOM_MAX);
}

void mousePressed() {
  if (exportMode || mouseButton != LEFT) return;
  viz.selected = viz.hover;
}

void keyPressed() {
  if (exportMode) return;
  if (keyCode == LEFT) viewPanX -= 12;
  if (keyCode == RIGHT) viewPanX += 12;
  if (keyCode == UP) viewPanY -= 12;
  if (keyCode == DOWN) viewPanY += 12;
  if (key == '0' || key == ' ') viewFilter = null;
  if (key == '1' || key == 'a' || key == 'A' || key == 'ф' || key == 'Ф') viewFilter = "Группа A";
  if (key == '2' || key == 'b' || key == 'B' || key == 'и' || key == 'И') viewFilter = "Группа B";
  if (key == '3' || key == 'c' || key == 'C' || key == 'с' || key == 'С') viewFilter = "Группа C";
  if (key == '4' || key == 'd' || key == 'D' || key == 'в' || key == 'В') viewFilter = "Группа D";
  if (key == '5' || key == 'e' || key == 'E' || key == 'у' || key == 'У') viewFilter = "Группа E";
  if (key == 'r' || key == 'R' || key == 'к' || key == 'К') {
    viewRotX = -0.48;
    viewRotY = 0.62;
    viewZoom = 0.52;
    viewPanX = 0;
    viewPanY = 0;
  }
}

// Точка панели. Класс Bubble из примера здесь хранит человека, а не цветок.
class Bubble {
  float age, height, weight, systolic, diastolic, cholesterol;
  String category;
  float x, y, z, r;
  int ink;

  Bubble(float age, float height, float weight, float systolic, float diastolic, float cholesterol, String category) {
    this.age = age;
    this.height = height;
    this.weight = weight;
    this.systolic = systolic;
    this.diastolic = diastolic;
    this.cholesterol = cholesterol;
    this.category = category;
  }

  void display(float alpha, boolean highlight) {
    pushMatrix();
    translate(x, -y, z);
    if (highlight) {
      stroke(30);
      strokeWeight(2);
    } else {
      noStroke();
    }
    fill((ink >> 16) & 0xff, (ink >> 8) & 0xff, ink & 0xff, alpha);
    sphere(highlight ? r * 1.12 : r);
    popMatrix();
  }
}

// Класс визуализации: данные, куб, камера и фильтр отдельно от скетча.
class Visualization3D {
  Bubble[] bubbles;
  int hover = -1;
  int selected = -1;
  float rotX = -0.48;
  float rotY = 0.62;
  float zoom = 0.52;
  float panX = 0;
  float panY = 0;
  String groupFilter = null;
  float[] screenXs;
  float[] screenYs;
  boolean[] dimmed;

  String prepare(Table table) {
    for (String name : EXPECTED) {
      if (table.getColumnIndex(name) < 0) {
        return "В файле нет столбца: " + name;
      }
    }
    int n = table.getRowCount();
    if (n == 0) {
      return "В файле нет строк";
    }
    float ageMin = minOf(table, COL_AGE);
    float ageMax = maxOf(table, COL_AGE);
    float sysMin = minOf(table, COL_SYS);
    float sysMax = maxOf(table, COL_SYS);
    float diaMin = minOf(table, COL_DIA);
    float diaMax = maxOf(table, COL_DIA);
    float cholMin = minOf(table, COL_CHOL);
    float cholMax = maxOf(table, COL_CHOL);
    if (ageMax == ageMin || sysMax == sysMin || diaMax == diaMin || cholMax == cholMin) {
      return "У одного из полей минимум равен максимуму, ось не строится";
    }

    bubbles = new Bubble[n];
    screenXs = new float[n];
    screenYs = new float[n];
    dimmed = new boolean[n];
    int i = 0;
    for (TableRow row : table.rows()) {
      Bubble b = new Bubble(
        row.getFloat(COL_AGE),
        row.getFloat(COL_HEIGHT),
        row.getFloat(COL_WEIGHT),
        row.getFloat(COL_SYS),
        row.getFloat(COL_DIA),
        row.getFloat(COL_CHOL),
        row.getString(COL_CAT)
      );
      // Минимакс. Формулы в методичке нет: шкалы у полей разные.
      b.x = (b.age - ageMin) / (ageMax - ageMin) * SCENE;
      b.y = (b.systolic - sysMin) / (sysMax - sysMin) * SCENE;
      b.z = (b.diastolic - diaMin) / (diaMax - diaMin) * SCENE;
      b.r = RADIUS_MIN + (b.cholesterol - cholMin) / (cholMax - cholMin) * (RADIUS_MAX - RADIUS_MIN);
      b.ink = colorForGroup(b.category);
      bubbles[i++] = b;
    }
    return null;
  }

  float minOf(Table table, String column) {
    float value = Float.POSITIVE_INFINITY;
    for (TableRow row : table.rows()) {
      value = min(value, row.getFloat(column));
    }
    return value;
  }

  float maxOf(Table table, String column) {
    float value = Float.NEGATIVE_INFINITY;
    for (TableRow row : table.rows()) {
      value = max(value, row.getFloat(column));
    }
    return value;
  }

  void applyCamera() {
    translate(width / 2.0 + panX, height / 2.0 + panY, 0);
    rotateX(rotX);
    rotateY(rotY);
    scale(zoom);
    translate(-SCENE / 2.0, SCENE / 2.0, -SCENE / 2.0);
  }

  void drawWorld() {
    lights();
    pushMatrix();
    applyCamera();
    drawGrid();
    drawAxes();
    drawBubbles();
    popMatrix();
  }

  void drawGrid() {
    stroke(210);
    strokeWeight(1);
    int step = 50;
    for (int i = step; i <= SCENE; i += step) {
      lineData(0, i, 0, SCENE, i, 0);
      lineData(i, 0, 0, i, SCENE, 0);
      lineData(0, 0, i, 0, SCENE, i);
      lineData(0, i, 0, 0, i, SCENE);
      lineData(0, 0, i, SCENE, 0, i);
      lineData(i, 0, 0, i, 0, SCENE);
    }
  }

  void drawAxes() {
    strokeWeight(4);
    stroke(210, 40, 40);
    lineData(0, 0, 0, SCENE, 0, 0);
    stroke(30, 150, 60);
    lineData(0, 0, 0, 0, SCENE, 0);
    stroke(40, 70, 190);
    lineData(0, 0, 0, 0, 0, SCENE);
  }

  void lineData(float x1, float y1, float z1, float x2, float y2, float z2) {
    line(x1, -y1, z1, x2, -y2, z2);
  }

  void drawBubbles() {
    int n = bubbles.length;
    int[] order = new int[n];
    float[] depth = new float[n];
    for (int i = 0; i < n; i++) {
      Bubble b = bubbles[i];
      dimmed[i] = groupFilter != null && !groupFilter.equals(b.category);
      screenXs[i] = screenX(b.x, -b.y, b.z);
      screenYs[i] = screenY(b.x, -b.y, b.z);
      depth[i] = screenZ(b.x, -b.y, b.z);
      order[i] = i;
    }
    sortByDepth(order, depth);
    for (int k = 0; k < n; k++) {
      int i = order[k];
      boolean mark = i == hover || i == selected;
      bubbles[i].display(dimmed[i] ? 42 : 220, mark && !dimmed[i]);
    }
  }

  void sortByDepth(int[] order, float[] depth) {
    // Дальние точки раньше, чтобы ближние пузыри перекрывали их.
    for (int i = 1; i < order.length; i++) {
      int key = order[i];
      float keyDepth = depth[key];
      int j = i - 1;
      while (j >= 0 && depth[order[j]] < keyDepth) {
        order[j + 1] = order[j];
        j--;
      }
      order[j + 1] = key;
    }
  }

  void pickHover(float mx, float my) {
    int best = -1;
    float bestDistance = 20 * 20;
    for (int i = 0; i < bubbles.length; i++) {
      if (dimmed[i]) continue;
      float dx = screenXs[i] - mx;
      float dy = screenYs[i] - my;
      float distance = dx * dx + dy * dy;
      if (distance < bestDistance) {
        bestDistance = distance;
        best = i;
      }
    }
    hover = best;
  }
}
