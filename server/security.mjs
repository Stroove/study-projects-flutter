import { randomBytes, scryptSync, timingSafeEqual } from "node:crypto";
export const secret = () => randomBytes(24).toString("hex");
export function hash(value) {
  const salt = randomBytes(16).toString("hex");
  return `${salt}:${scryptSync(value, salt, 64).toString("hex")}`;
}
export function matches(value, encoded) {
  const [salt, digest] = encoded.split(":");
  return timingSafeEqual(
    scryptSync(value, salt, 64),
    Buffer.from(digest, "hex"),
  );
}
export function requireText(value, label, maximum = 200) {
  if (
    typeof value !== "string" ||
    !value.trim() ||
    value.trim().length > maximum
  ) {
    throw new Error(`${label}: заполните поле (до ${maximum} символов)`);
  }
  return value.trim();
}
export function password(value) {
  if (typeof value !== "string" || value.length < 8 || value.length > 128) {
    throw new Error("Пароль должен содержать от 8 до 128 символов");
  }
  return value;
}
export function email(value) {
  const result = requireText(value, "Почта").toLowerCase();
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(result))
    throw new Error("Проверьте адрес почты");
  return result;
}
