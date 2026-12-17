const express = require("express")
const cors = require("cors")
const bodyParser = require("body-parser")
const dotenv = require("dotenv")

// Load environment variables
dotenv.config()

// Import routes
const authRoutes = require("./routes/auth.routes")
const patientRoutes = require("./routes/patient.routes")
const visitRoutes = require("./routes/visit.routes")
const nurseRoutes = require("./routes/nurse.routes")

// Initialize express app
const app = express()

// Middleware
app.use(cors())
app.use(bodyParser.json())
app.use(bodyParser.urlencoded({ extended: true }))

// Simple route for testing
app.get("/", (req, res) => {
  res.json({ message: "Welcome to Healora Healthcare API" })
})

// Routes
app.use("/api/auth", authRoutes)
app.use("/api/patients", patientRoutes)
app.use("/api/visits", visitRoutes)
app.use("/api/nurses", nurseRoutes)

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

// Set port and start server
const PORT = process.env.PORT || 5000
app.listen(PORT, () => {
  console.log(`Server is running on port ${PORT}`)
})
