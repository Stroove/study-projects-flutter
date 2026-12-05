import { existsSync, readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { initializeApp, cert } from "firebase-admin/app";
import { getMessaging } from "firebase-admin/messaging";
import { db } from "./database.mjs";

const credentialsPath =
  process.env.GOOGLE_APPLICATION_CREDENTIALS ||
  fileURLToPath(new URL("./service-account.json", import.meta.url));
let messaging;
export const pushConfigured = existsSync(credentialsPath);
if (pushConfigured) {
  const credentials = JSON.parse(readFileSync(credentialsPath, "utf8"));
  messaging = getMessaging(initializeApp({ credential: cert(credentials) }));
}

// Jobs are inserted in the same SQLite transaction as the assigned task.
export function enqueuePush(notificationId, userId) {
  db.prepare(
    `INSERT INTO push_jobs (notification_id,registration_id)
    SELECT ?, d.registration_id FROM devices d JOIN sessions s ON s.token=d.session_token
    JOIN users u ON u.id=d.user_id
    WHERE d.user_id=? AND s.expires>? AND u.notifications=1`,
  ).run(notificationId, userId, Date.now());
}

let sending = false;
async function deliverPending() {
  if (!messaging || sending) return;
  sending = true;
  try {
    const jobs = db
      .prepare(
        `SELECT j.*, n.title, n.task_id, n.user_id, u.notifications
      FROM push_jobs j JOIN notifications n ON n.id=j.notification_id
      JOIN devices d ON d.registration_id=j.registration_id AND d.user_id=n.user_id
      JOIN sessions s ON s.token=d.session_token
      JOIN users u ON u.id=n.user_id
      WHERE j.next_attempt<=? AND s.expires>? LIMIT 20`,
      )
      .all(Date.now(), Date.now());
    for (const job of jobs) {
      if (!job.notifications) {
        removeJob(job);
        continue;
      }
      try {
        await messaging.send({
          token: job.registration_id,
          notification: { title: "Новая задача", body: job.title },
          data: {
            taskId: job.task_id,
            userId: job.user_id,
            notificationId: job.notification_id,
          },
          android: {
            priority: "high",
            ttl: 86400000,
            notification: {
              channelId: "task_assignments",
              icon: "ic_notification",
              tag: job.notification_id,
              sound: "default",
            },
          },
        });
        removeJob(job);
      } catch (error) {
        if (
          [
            "messaging/registration-token-not-registered",
            "messaging/invalid-registration-token",
          ].includes(error.code)
        ) {
          db.prepare("DELETE FROM devices WHERE registration_id=?").run(
            job.registration_id,
          );
        } else {
          const attempts = job.attempts + 1;
          db.prepare(
            "UPDATE push_jobs SET attempts=?,next_attempt=? WHERE notification_id=? AND registration_id=?",
          ).run(
            attempts,
            Date.now() + Math.min(300000, 5000 * 2 ** Math.min(attempts, 6)),
            job.notification_id,
            job.registration_id,
          );
          console.error("Push delivery failed:", error.code || error.message);
        }
      }
    }
  } finally {
    sending = false;
  }
}
function removeJob(job) {
  db.prepare(
    "DELETE FROM push_jobs WHERE notification_id=? AND registration_id=?",
  ).run(job.notification_id, job.registration_id);
}
export function startPushWorker() {
  if (!pushConfigured)
    console.log("Firebase credentials are missing. Push delivery is disabled.");
  const timer = setInterval(
    () =>
      deliverPending().catch((error) =>
        console.error("Push worker:", error.message),
      ),
    5000,
  );
  timer.unref();
}
