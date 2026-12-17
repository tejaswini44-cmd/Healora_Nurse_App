const db = require("../config/db.config")
const bcrypt = require("bcryptjs")
const jwt = require("jsonwebtoken")
const crypto = require("crypto")

// Login
exports.login = async (req, res) => {
  try {
    const { email, password } = req.body

    // Validate input
    if (!email || !password) {
      return res.status(400).json({ message: "Email and password are required" })
    }

    // Find nurse by email
    const nurses = await db.query("SELECT * FROM nurses WHERE email = ?", [email])

    if (nurses.length === 0) {
      return res.status(401).json({ message: "Invalid email or password" })
    }

    const nurse = nurses[0]

    // Check password
    const isPasswordValid = await bcrypt.compare(password, nurse.password)

    if (!isPasswordValid) {
      return res.status(401).json({ message: "Invalid email or password" })
    }

    // Generate JWT token - Set isAdmin based on email only
    const token = jwt.sign(
      {
        id: nurse.id,
        name: nurse.name,
        email: nurse.email,
        isAdmin: nurse.email === "admin@healora.com", // Simple admin check based on email
      },
      process.env.JWT_SECRET,
      { expiresIn: "24h" },
    )

    // Check if nurse has profile image
    const hasProfileImage = await db.query(
      "SELECT COUNT(*) as count FROM nurses WHERE id = ? AND profile_photo IS NOT NULL",
      [nurse.id],
    )
    const profileImageExists = hasProfileImage[0].count > 0

    // Return user info and token
    res.status(200).json({
      id: nurse.id,
      name: nurse.name,
      email: nurse.email,
      token: token,
      isAdmin: nurse.email === "admin@healora.com", // Simple admin check based on email
      photoUrl: profileImageExists ? `/api/nurses/${nurse.id}/profile-image` : null,
    })
  } catch (error) {
    console.error("Login error:", error)
    res.status(500).json({ message: "Error during login" })
  }
}

// Forgot password
exports.forgotPassword = async (req, res) => {
  try {
    const { email } = req.body

    if (!email) {
      return res.status(400).json({ message: "Email is required" })
    }

    console.log(`Processing forgot password request for email: ${email}`)

    // Find nurse by email
    const nurses = await db.query("SELECT * FROM nurses WHERE email = ?", [email])

    if (nurses.length === 0) {
      console.log(`No nurse found with email: ${email}`)
      // Don't reveal that the email doesn't exist for security reasons
      return res.status(200).json({
        message: "If your email exists in our system, you will receive reset instructions.",
      })
    }

    console.log(`Nurse found with email: ${email}`)

    // In a real app, send email with reset link
    // For demo purposes, just return success
    res.status(200).json({
      message: "Password reset initiated. Please proceed to reset your password.",
    })
  } catch (error) {
    console.error("Forgot password error:", error)
    res.status(500).json({ message: "Error processing forgot password request" })
  }
}

// Reset password
exports.resetPassword = async (req, res) => {
  try {
    const { email, password } = req.body

    if (!email || !password) {
      return res.status(400).json({ message: "Email and new password are required" })
    }

    console.log(`Processing password reset for email: ${email}`)

    // Find nurse by email
    const nurses = await db.query("SELECT * FROM nurses WHERE email = ?", [email])

    if (nurses.length === 0) {
      console.log(`No nurse found with email: ${email}`)
      return res.status(404).json({ message: "Nurse not found" })
    }

    const nurse = nurses[0]

    console.log(`Valid email for password reset: ${email}, updating password`)

    // Hash new password
    const hashedPassword = await bcrypt.hash(password, 10)

    // Update password
    await db.query(
      `
      UPDATE nurses 
      SET password = ?
      WHERE email = ?
    `,
      [hashedPassword, email],
    )

    console.log(`Password successfully reset for email: ${email}`)

    res.status(200).json({ message: "Password reset successful" })
  } catch (error) {
    console.error("Reset password error:", error)
    res.status(500).json({ message: "Error resetting password" })
  }
}

// Change password
exports.changePassword = async (req, res) => {
  try {
    const { currentPassword, newPassword } = req.body
    const nurseId = req.user.id

    if (!currentPassword || !newPassword) {
      return res.status(400).json({ message: "Current password and new password are required" })
    }

    // Find nurse
    const nurses = await db.query("SELECT * FROM nurses WHERE id = ?", [nurseId])

    if (nurses.length === 0) {
      return res.status(404).json({ message: "Nurse not found" })
    }

    const nurse = nurses[0]

    // Verify current password
    const isPasswordValid = await bcrypt.compare(currentPassword, nurse.password)

    if (!isPasswordValid) {
      return res.status(401).json({ message: "Current password is incorrect" })
    }

    // Hash new password
    const hashedPassword = await bcrypt.hash(newPassword, 10)

    // Update password
    await db.query(
      `
      UPDATE nurses 
      SET password = ?
      WHERE id = ?
    `,
      [hashedPassword, nurseId],
    )

    res.status(200).json({ message: "Password changed successfully" })
  } catch (error) {
    console.error("Change password error:", error)
    res.status(500).json({ message: "Error changing password" })
  }
}
