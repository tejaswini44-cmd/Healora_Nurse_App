const db = require("../config/db.config")
const bcrypt = require("bcryptjs")
const fs = require("fs")

// Get nurse profile
exports.getNurseProfile = async (req, res) => {
  try {
    const nurseId = req.user.id

    const nurses = await db.query(
      "SELECT id, name, email, phone, experience, address, nurse_id FROM nurses WHERE id = ?",
      [nurseId],
    )

    if (nurses.length === 0) {
      return res.status(404).json({ message: "Nurse profile not found" })
    }

    const nurse = nurses[0]

    // Check if nurse has profile image
    const hasProfileImage = await db.query(
      "SELECT COUNT(*) as count FROM nurses WHERE id = ? AND profile_photo IS NOT NULL",
      [nurseId],
    )
    const profileImageExists = hasProfileImage[0].count > 0

    // Format response
    const response = {
      id: nurse.id.toString(),
      name: nurse.name,
      email: nurse.email,
      phoneNumber: nurse.phone,
      experience: nurse.experience,
      address: nurse.address,
      emergencyContact: "Not specified", // Default value since column doesn't exist
      nurseId: nurse.nurse_id,
      photoUrl: profileImageExists ? `/api/nurses/${nurseId}/profile-image` : null,
    }

    res.status(200).json(response)
  } catch (error) {
    console.error("Error fetching nurse profile:", error)
    res.status(500).json({ message: "Error fetching nurse profile" })
  }
}

// Get nurse profile image
exports.getNurseProfileImage = async (req, res) => {
  try {
    const { id } = req.params

    const images = await db.query(
      "SELECT profile_photo as nurse_image, 'image/jpeg' as nurse_image_type FROM nurses WHERE id = ? AND profile_photo IS NOT NULL",
      [id],
    )

    if (images.length === 0 || !images[0].nurse_image) {
      return res.status(404).json({ message: "Profile image not found" })
    }

    const contentType = images[0].nurse_image_type || "image/jpeg"
    res.setHeader("Content-Type", contentType)
    res.send(images[0].nurse_image)
  } catch (error) {
    console.error("Error fetching nurse profile image:", error)
    res.status(500).json({ message: "Error fetching nurse profile image" })
  }
}

// Update nurse profile
exports.updateNurseProfile = async (req, res) => {
  try {
    const nurseId = req.user.id
    const { name, phone, experience, address, current_password, new_password } = req.body

    // Check if nurse exists
    const existingNurse = await db.query("SELECT * FROM nurses WHERE id = ?", [nurseId])

    if (existingNurse.length === 0) {
      return res.status(404).json({ message: "Nurse profile not found" })
    }

    // Start a transaction
    const connection = await db.pool.getConnection()
    await connection.beginTransaction()

    try {
      // Handle password update if provided
      if (current_password && new_password) {
        // Verify current password
        const isPasswordValid = await bcrypt.compare(current_password, existingNurse[0].password)

        if (!isPasswordValid) {
          await connection.release()
          return res.status(400).json({ message: "Current password is incorrect" })
        }

        // Hash new password
        const hashedPassword = await bcrypt.hash(new_password, 10)

        // Update password
        await connection.execute(
          `
          UPDATE nurses 
          SET password = ?
          WHERE id = ?
        `,
          [hashedPassword, nurseId],
        )
      }

      // Handle profile image update
      let profile_photo = existingNurse[0].profile_photo

      if (req.file) {
        profile_photo = fs.readFileSync(req.file.path)
        // Remove the temporary file
        fs.unlinkSync(req.file.path)
      }

      // Update nurse profile
      await connection.execute(
        `
        UPDATE nurses 
        SET name = ?, phone = ?, experience = ?, address = ?, profile_photo = ?
        WHERE id = ?
      `,
        [
          name || existingNurse[0].name,
          phone !== undefined ? phone : existingNurse[0].phone,
          experience !== undefined ? experience : existingNurse[0].experience,
          address !== undefined ? address : existingNurse[0].address,
          profile_photo,
          nurseId,
        ],
      )

      // Commit transaction
      await connection.commit()

      // Get updated nurse profile
      const [updatedNurse] = await connection.execute(
        "SELECT id, name, email, phone, experience, address, nurse_id FROM nurses WHERE id = ?",
        [nurseId],
      )

      connection.release()

      // Format response
      const response = {
        id: updatedNurse[0].id.toString(),
        name: updatedNurse[0].name,
        email: updatedNurse[0].email,
        phoneNumber: updatedNurse[0].phone,
        experience: updatedNurse[0].experience,
        address: updatedNurse[0].address,
        emergencyContact: "Not specified", // Default value since column doesn't exist
        nurseId: updatedNurse[0].nurse_id,
        photoUrl: profile_photo ? `/api/nurses/${nurseId}/profile-image` : null,
      }

      res.status(200).json(response)
    } catch (error) {
      // Rollback transaction on error
      await connection.rollback()
      connection.release()
      throw error
    }
  } catch (error) {
    console.error("Error updating nurse profile:", error)
    res.status(500).json({ message: "Error updating nurse profile" })
  }
}

// Get all nurses (admin only)
exports.getAllNurses = async (req, res) => {
  try {
    // Check if user is admin
    if (!req.user.isAdmin) {
      return res.status(403).json({ message: "Access denied. Admin privileges required." })
    }

    const nurses = await db.query(
      "SELECT id, name, email, phone, experience, address, nurse_id, created_at FROM nurses",
    )

    // Format response to include expected fields
    const formattedNurses = nurses.map((nurse) => ({
      id: nurse.id.toString(),
      name: nurse.name,
      email: nurse.email,
      phoneNumber: nurse.phone,
      experience: nurse.experience,
      address: nurse.address,
      emergencyContact: "Not specified", // Default value since column doesn't exist
      nurseId: nurse.nurse_id,
      createdAt: nurse.created_at,
    }))

    res.status(200).json(formattedNurses)
  } catch (error) {
    console.error("Error fetching nurses:", error)
    res.status(500).json({ message: "Error fetching nurses" })
  }
}

// Create new nurse (admin only)
exports.createNurse = async (req, res) => {
  try {
    // Check if user is admin
    if (!req.user.isAdmin) {
      return res.status(403).json({ message: "Access denied. Admin privileges required." })
    }

    const { name, email, password, phone, experience, address, nurse_id } = req.body

    // Validate required fields
    if (!name || !email || !password) {
      return res.status(400).json({ message: "Name, email and password are required" })
    }

    // Check if email already exists
    const existingNurse = await db.query("SELECT * FROM nurses WHERE email = ?", [email])

    if (existingNurse.length > 0) {
      return res.status(400).json({ message: "Email already in use" })
    }

    // Hash password
    const hashedPassword = await bcrypt.hash(password, 10)

    // Handle profile image
    let profile_photo = null

    if (req.file) {
      profile_photo = fs.readFileSync(req.file.path)
      // Remove the temporary file
      fs.unlinkSync(req.file.path)
    }

    // Insert nurse into database
    const result = await db.query(
      `
      INSERT INTO nurses 
      (name, email, password, phone, experience, address, nurse_id, profile_photo)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?)
    `,
      [
        name,
        email,
        hashedPassword,
        phone || null,
        experience || null,
        address || null,
        nurse_id || null,
        profile_photo,
      ],
    )

    if (result.affectedRows === 1) {
      const newNurse = await db.query(
        "SELECT id, name, email, phone, experience, address, nurse_id, created_at FROM nurses WHERE id = ?",
        [result.insertId],
      )

      // Format response
      const response = {
        id: newNurse[0].id.toString(),
        name: newNurse[0].name,
        email: newNurse[0].email,
        phoneNumber: newNurse[0].phone,
        experience: newNurse[0].experience,
        address: newNurse[0].address,
        emergencyContact: "Not specified", // Default value since column doesn't exist
        nurseId: newNurse[0].nurse_id,
        photoUrl: profile_photo ? `/api/nurses/${result.insertId}/profile-image` : null,
      }

      res.status(201).json(response)
    } else {
      res.status(400).json({ message: "Failed to create nurse" })
    }
  } catch (error) {
    console.error("Error creating nurse:", error)
    res.status(500).json({ message: "Error creating nurse" })
  }
}

// Delete nurse (admin only)
exports.deleteNurse = async (req, res) => {
  try {
    // Check if user is admin
    if (!req.user.isAdmin) {
      return res.status(403).json({ message: "Access denied. Admin privileges required." })
    }

    const { id } = req.params

    // Check if nurse exists
    const existingNurse = await db.query("SELECT * FROM nurses WHERE id = ?", [id])

    if (existingNurse.length === 0) {
      return res.status(404).json({ message: "Nurse not found" })
    }

    // Prevent deleting the admin nurse
    if (existingNurse[0].email === "admin@healora.com") {
      return res.status(400).json({ message: "Cannot delete the admin nurse" })
    }

    // Delete nurse
    const result = await db.query("DELETE FROM nurses WHERE id = ?", [id])

    if (result.affectedRows === 1) {
      res.status(200).json({ message: "Nurse deleted successfully" })
    } else {
      res.status(400).json({ message: "Failed to delete nurse" })
    }
  } catch (error) {
    console.error("Error deleting nurse:", error)
    res.status(500).json({ message: "Error deleting nurse" })
  }
}
