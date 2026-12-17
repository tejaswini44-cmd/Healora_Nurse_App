const express = require("express")
const cors = require("cors")
const bodyParser = require("body-parser")
const dotenv = require("dotenv")
const path = require("path")

// Load environment variables
dotenv.config()

// Import routes
const authRoutes = require("./routes/auth.routes")
const patientRoutes = require("./routes/patient.routes")
const visitRoutes = require("./routes/visit.routes")
const nurseRoutes = require("./routes/nurse.routes")
const prescriptionRoutes = require("./routes/prescription.routes")
const { testConnection } = require("./config/db.config")

// Initialize express app
const app = express()

// Middleware
app.use(cors())
app.use(bodyParser.json({ limit: "50mb" }))
app.use(bodyParser.urlencoded({ extended: true, limit: "50mb" }))

// Serve uploaded files (for development/testing only)
app.use("/uploads", express.static(path.join(__dirname, "uploads")))

// Test database connection
testConnection()

// Simple route for testing - THIS IS IMPORTANT
app.get("/", (req, res) => {
  res.json({ message: "Welcome to Healora Healthcare API" })
})

// Routes
app.use("/api/auth", authRoutes)
app.use("/api/patients", patientRoutes)
app.use("/api/visits", visitRoutes)
app.use("/api/nurses", nurseRoutes)
app.use("/api/prescriptions", prescriptionRoutes)

// Handle 404
app.use((req, res) => {
  res.status(404).json({ message: "Route not found" })
})

// Error handler
app.use((err, req, res, next) => {
  console.error(err.stack)
  res.status(500).json({
    message: "Internal server error",
    error: process.env.NODE_ENV === "development" ? err.message : undefined,
  })
})

// Set port and start server - Listen on all interfaces
const PORT = process.env.PORT || 3000
app.listen(PORT, "0.0.0.0", () => {
  console.log(`Server is running on port ${PORT}`)
  console.log(`Local access: http://localhost:${PORT}`)
  console.log(`Network access: http://192.168.235.96:${PORT}`)
  console.log(`Server accessible from all network interfaces`)
})
