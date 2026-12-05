import { createServer } from "node:http";
import { randomUUID, randomBytes } from "node:crypto";
import { db, transaction } from "./database.mjs";
import { enqueuePush, startPushWorker, pushConfigured } from "./push.mjs";
import {
  secret,
  hash,
  matches,
  requireText,
  password,
  email,
} from "./security.mjs";

const one = (sql, ...args) => db.prepare(sql).get(...args);
const all = (sql, ...args) => db.prepare(sql).all(...args);
const run = (sql, ...args) => db.prepare(sql).run(...args);
function assert(condition, message = "Нет доступа") {
  if (!condition) throw new Error(message);
}
function session(userId) {
  const token = secret();
  run(
    "INSERT INTO sessions VALUES (?, ?, ?)",
    token,
    userId,
    Date.now() + 30 * 86400000,
  );
  return { token };
}
function member(projectId, userId) {
  assert(
    one(
      "SELECT 1 FROM members WHERE project_id=? AND user_id=?",
      projectId,
      userId,
    ),
  );
  return one("SELECT * FROM projects WHERE id=?", projectId);
}
function owner(projectId, userId) {
  const project = member(projectId, userId);
  assert(
    project.owner_id === userId,
    "Управлять задачами может владелец проекта",
  );
  return project;
}
function taskFields(body, projectId) {
  const assignee = requireText(body.assignee_id, "Исполнитель");
  assert(
    one(
      "SELECT 1 FROM members WHERE project_id=? AND user_id=?",
      projectId,
      assignee,
    ),
    "Исполнитель должен быть участником проекта",
  );
  const due = requireText(body.due, "Срок");
  assert(
    /^\d{4}-\d{2}-\d{2}$/.test(due) &&
      !Number.isNaN(Date.parse(due)) &&
      new Date(due).toISOString().slice(0, 10) === due,
    "Некорректная дата",
  );
  return [
    requireText(body.title, "Название", 100),
    requireText(body.description, "Описание", 2000),
    assignee,
    due,
  ];
}
function notify(taskId, userId, title) {
  const notificationId = randomUUID();
  run(
    "INSERT INTO notifications VALUES (?, ?, ?, ?, ?, 0)",
    notificationId,
    userId,
    taskId,
    title,
    new Date().toISOString(),
  );
  enqueuePush(notificationId, userId);
}
function snapshot(user) {
  const projects = all(
    `SELECT p.*, (SELECT count(*) FROM tasks t WHERE t.project_id=p.id) task_count,
    (SELECT count(*) FROM tasks t WHERE t.project_id=p.id AND t.status='done') done_count
    FROM projects p JOIN members m ON m.project_id=p.id WHERE m.user_id=? ORDER BY p.rowid DESC`,
    user.id,
  );
  // Invite codes are visible to the project owner.
  for (const project of projects)
    if (project.owner_id !== user.id) project.code = "";
  return {
    user: {
      id: user.id,
      name: user.name,
      email: user.email,
      notifications: Boolean(user.notifications),
      pushConfigured,
    },
    projects,
    members: all(
      `SELECT m.project_id, u.id, u.name, u.email FROM members m JOIN users u ON u.id=m.user_id
      WHERE m.project_id IN (SELECT project_id FROM members WHERE user_id=?)`,
      user.id,
    ),
    tasks: all(
      `SELECT t.*, u.name assignee_name, p.title project_title FROM tasks t
      JOIN users u ON u.id=t.assignee_id JOIN projects p ON p.id=t.project_id
      WHERE t.project_id IN (SELECT project_id FROM members WHERE user_id=?) ORDER BY t.due, t.rowid DESC`,
      user.id,
    ),
    notifications: all(
      "SELECT * FROM notifications WHERE user_id=? ORDER BY created DESC",
      user.id,
    ),
  };
}
function route(method, path, body, token) {
  if (method === "GET" && path === "/health")
    return { service: "study-projects", version: 1, pushConfigured };
  if (method === "POST" && path === "/register") {
    const address = email(body.email);
    assert(
      !one("SELECT id FROM users WHERE email=?", address),
      "Эта почта уже зарегистрирована",
    );
    const name = requireText(body.name, "Имя", 60);
    const encoded = hash(password(body.password));
    const recovery = randomBytes(12).toString("hex").toUpperCase();
    return transaction(() => {
      const id = randomUUID();
      run(
        "INSERT INTO users (id,name,email,password,recovery) VALUES (?,?,?,?,?)",
        id,
        name,
        address,
        encoded,
        hash(recovery),
      );
      return { ...session(id), recovery };
    });
  }
  if (method === "POST" && path === "/login") {
    const user = one("SELECT * FROM users WHERE email=?", email(body.email));
    assert(
      user && matches(String(body.password), user.password),
      "Неверная почта или пароль",
    );
    return session(user.id);
  }
  if (method === "POST" && path === "/recover") {
    const user = one("SELECT * FROM users WHERE email=?", email(body.email));
    assert(
      user &&
        matches(String(body.recovery).trim().toUpperCase(), user.recovery),
      "Неверная почта или код восстановления",
    );
    const encoded = hash(password(body.password));
    transaction(() => {
      run("UPDATE users SET password=? WHERE id=?", encoded, user.id);
      run("DELETE FROM sessions WHERE user_id=?", user.id);
    });
    return { ok: true };
  }
  const user = one(
    `SELECT u.* FROM users u JOIN sessions s ON s.user_id=u.id WHERE s.token=? AND s.expires>?`,
    token,
    Date.now(),
  );
  if (!user) return { unauthorized: true };
  if (method === "GET" && path === "/state") return snapshot(user);
  if (method === "POST" && path === "/devices") {
    const registrationId = requireText(
      body.registrationId,
      "Идентификатор устройства",
      4096,
    );
    transaction(() => {
      run(
        "DELETE FROM push_jobs WHERE registration_id=? AND notification_id IN (SELECT id FROM notifications WHERE user_id<>?)",
        registrationId,
        user.id,
      );
      run(
        `INSERT INTO devices VALUES (?,?,?) ON CONFLICT(registration_id)
      DO UPDATE SET user_id=excluded.user_id,session_token=excluded.session_token`,
        registrationId,
        user.id,
        token,
      );
    });
    return { ok: true };
  }
  if (method === "POST" && path === "/push/test") {
    assert(
      pushConfigured,
      "Добавьте ключ Firebase на сервер и перезапустите его",
    );
    assert(user.notifications, "Уведомления выключены в настройках");
    assert(
      one(
        "SELECT 1 FROM devices WHERE user_id=? AND session_token=?",
        user.id,
        token,
      ),
      "Устройство ещё не зарегистрировано для push",
    );
    const task = one(
      "SELECT id FROM tasks WHERE assignee_id=? LIMIT 1",
      user.id,
    );
    assert(task, "Сначала создайте задачу и назначьте её себе");
    transaction(() =>
      notify(task.id, user.id, "Проверка push. Нажмите, чтобы открыть задачу"),
    );
    return { ok: true };
  }
  if (method === "POST" && path === "/logout") {
    run("DELETE FROM sessions WHERE token=?", token);
    return { ok: true };
  }
  if (method === "PATCH" && path === "/profile") {
    run(
      "UPDATE users SET name=? WHERE id=?",
      requireText(body.name, "Имя", 60),
      user.id,
    );
    return { ok: true };
  }
  if (method === "PATCH" && path === "/settings") {
    assert(typeof body.notifications === "boolean", "Некорректные настройки");
    run(
      "UPDATE users SET notifications=? WHERE id=?",
      Number(body.notifications),
      user.id,
    );
    if (!body.notifications) {
      run(
        "DELETE FROM push_jobs WHERE notification_id IN (SELECT id FROM notifications WHERE user_id=?)",
        user.id,
      );
    }
    return { ok: true };
  }
  if (method === "POST" && path === "/projects") {
    const id = randomUUID();
    transaction(() => {
      run(
        "INSERT INTO projects VALUES (?,?,?,?,?)",
        id,
        requireText(body.title, "Название", 100),
        requireText(body.description, "Описание", 2000),
        user.id,
        randomBytes(5).toString("hex").toUpperCase(),
      );
      run("INSERT INTO members VALUES (?,?)", id, user.id);
    });
    return { id };
  }
  if (method === "POST" && path === "/join") {
    const project = one(
      "SELECT * FROM projects WHERE code=?",
      requireText(body.code, "Код").toUpperCase(),
    );
    assert(project, "Проект с таким кодом не найден");
    run("INSERT OR IGNORE INTO members VALUES (?,?)", project.id, user.id);
    return { id: project.id };
  }
  if (method === "POST" && path === "/tasks") {
    owner(body.project_id, user.id);
    const fields = taskFields(body, body.project_id);
    const id = randomUUID();
    transaction(() => {
      run(
        "INSERT INTO tasks (id,project_id,title,description,assignee_id,due) VALUES (?,?,?,?,?,?)",
        id,
        body.project_id,
        ...fields,
      );
      notify(id, fields[2], `Вам назначена задача «${fields[0]}»`);
    });
    return { id };
  }
  const taskRoute = path.match(/^\/tasks\/([^/]+)(\/status)?$/);
  if (taskRoute) {
    const task = one("SELECT * FROM tasks WHERE id=?", taskRoute[1]);
    assert(task, "Задача не найдена");
    const project = member(task.project_id, user.id);
    if (method === "PATCH" && taskRoute[2]) {
      assert(project.owner_id === user.id || task.assignee_id === user.id);
      assert(
        ["todo", "active", "done"].includes(body.status),
        "Некорректный статус",
      );
      run("UPDATE tasks SET status=? WHERE id=?", body.status, task.id);
      return { ok: true };
    }
    if (method === "PATCH") {
      owner(task.project_id, user.id);
      const fields = taskFields(body, task.project_id);
      transaction(() => {
        run(
          "UPDATE tasks SET title=?,description=?,assignee_id=?,due=? WHERE id=?",
          ...fields,
          task.id,
        );
        if (fields[2] !== task.assignee_id)
          notify(task.id, fields[2], `Вам назначена задача «${fields[0]}»`);
      });
      return { ok: true };
    }
  }
  if (method === "PATCH" && path === "/notifications/read") {
    run("UPDATE notifications SET seen=1 WHERE user_id=?", user.id);
    return { ok: true };
  }
  throw new Error("Операция не найдена");
}
startPushWorker();
const server = createServer(async (req, res) => {
  res.setHeader("Content-Type", "application/json; charset=utf-8");
  try {
    let input = "";
    for await (const chunk of req) {
      input += chunk;
      if (input.length > 16000) throw new Error("Слишком большой запрос");
    }
    const body = input ? JSON.parse(input) : {};
    const result = route(
      req.method,
      new URL(req.url, "http://localhost").pathname,
      body,
      req.headers.authorization?.replace(/^Bearer /, "") || "",
    );
    res.statusCode = result.unauthorized ? 401 : 200;
    res.end(
      JSON.stringify(
        result.unauthorized
          ? { error: "Сессия истекла. Войдите заново" }
          : result,
      ),
    );
  } catch (error) {
    res.statusCode = 400;
    res.end(JSON.stringify({ error: error.message }));
  }
});
server.listen(Number(process.env.PORT || 8080), "127.0.0.1", () =>
  console.log("Study Projects API listening on http://127.0.0.1:8080"),
);
