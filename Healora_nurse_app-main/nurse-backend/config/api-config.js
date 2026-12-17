// FILE: mobile-app/backend/config/api-config.js
const API_CONFIG = {
  // Doctor website API base URL - CHANGE THIS TO YOUR DOCTOR WEBSITE URL
  DOCTOR_API_BASE_URL: process.env.DOCTOR_API_URL || "http://localhost:3000/api",

  // Mobile API endpoints
  ENDPOINTS: {
    PATIENT_REGISTER: "/mobile/patients/register",
    NURSE_LOGIN: "/mobile/nurses/login",
    VISIT_CREATE: "/mobile/visits/create",
    PRESCRIPTION_CREATE: "/mobile/prescriptions/create",
    LAB_REPORT_UPLOAD: "/mobile/lab-reports/upload",
    SYNC_DATA: "/mobile/sync",
    PATIENT_LIST: "/mobile/patients/list",
  },

  // Database config (same as doctor website)
  DATABASE: {
    host: process.env.DB_HOST || "localhost",
    user: process.env.DB_USER || "root",
    password: process.env.DB_PASSWORD || "root",
    database: process.env.DB_DATABASE || "heal",
    port: Number.parseInt(process.env.DB_PORT || "3306"),
  },

  // JWT config (same as doctor website)
  JWT_SECRET: process.env.JWT_SECRET || "9505093983",
}

module.exports = API_CONFIG