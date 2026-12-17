const mysql = require("mysql2/promise")
const dotenv = require("dotenv")

dotenv.config()

// Create a connection pool
const pool = mysql.createPool({
  host: process.env.DB_HOST || "localhost",
  user: process.env.DB_USER || "root",
  password: process.env.DB_PASSWORD || "root",
  database: process.env.DB_NAME || "heal",
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0,
  supportBigNumbers: true,
  bigNumberStrings: true,
})

// Test database connection
async function testConnection() {
  try {
    const connection = await pool.getConnection()
    console.log("Database connection established successfully")
    connection.release()
    return true
  } catch (error) {
    console.error("Database connection failed:", error)
    return false
  }
}

// Execute query with parameters
async function query(sql, params) {
  try {
    // pool.execute returns [rowsOrOkPacket, fields]
    // We destructure to get just the rowsOrOkPacket
    const [results] = await pool.execute(sql, params)
    return results // Return rows array for SELECT, or OkPacket for INSERT/UPDATE/DELETE
  } catch (error) {
    console.error("Error executing query in db.config.js:", error.message) // Log the error
    throw error // Re-throw the error to be caught by the calling function
  }
}

module.exports = {
  pool,
  query,
  testConnection,
}
