const db = require("../config/db.config")
const fs = require("fs")

// Get all prescriptions
exports.getAllPrescriptions = async (req, res) => {
  try {
    const prescriptions = await db.query(
      `
      SELECT p.*, pt.fullname as patient_name
      FROM prescriptions p
      JOIN patients pt ON p.patient_id = pt.id
      ORDER BY p.created_at DESC
    `,
    )

    res.status(200).json(prescriptions)
  } catch (error) {
    console.error("Error fetching prescriptions:", error)
    res.status(500).json({ message: "Error fetching prescriptions" })
  }
}

// Get prescriptions by patient ID

exports.getPrescriptionsByPatientId = async (req, res) => {
  try {
    const { patientId } = req.params

    const prescriptions = await db.query(
      `
      SELECT p.*, pi.id as image_id
      FROM prescriptions p
      LEFT JOIN prescription_images pi ON p.id = pi.prescription_id
      WHERE p.patient_id = ?
      ORDER BY p.created_at DESC
    `,
      [patientId],
    )

    // Format prescriptions
    const formattedPrescriptions = prescriptions.map((prescription) => ({
      id: prescription.id.toString(),
      visitId: prescription.visit_id ? prescription.visit_id.toString() : null,
      diagnosis: prescription.diagnosis,
      notes: prescription.notes,
      medication: {
        name: prescription.medication_name,
        dosage: prescription.dosage,
        instructions: prescription.instructions,
      },
      createdAt: new Date(prescription.created_at),
      hasImage: prescription.image_id !== null,
      imageUrl: prescription.image_id ? `/api/patients/prescriptions/${prescription.id}/image` : null,
    }))

    res.status(200).json(formattedPrescriptions)
  } catch (error) {
    console.error("Error fetching patient prescriptions:", error)
    res.status(500).json({ message: "Error fetching patient prescriptions" })
  }
}

// Get prescription by ID
exports.getPrescriptionById = async (req, res) => {
  try {
    const { id } = req.params

    const prescriptions = await db.query(
      `
      SELECT p.*, pi.id as image_id
      FROM prescriptions p
      LEFT JOIN prescription_images pi ON p.id = pi.prescription_id
      WHERE p.id = ?
    `,
      [id],
    )

    if (prescriptions.length === 0) {
      return res.status(404).json({ message: "Prescription not found" })
    }

    const prescription = prescriptions[0]

    // Format response
    const response = {
      id: prescription.id.toString(),
      patientId: prescription.patient_id.toString(),
      visitId: prescription.visit_id ? prescription.visit_id.toString() : null,
      diagnosis: prescription.diagnosis,
      notes: prescription.notes,
      medication: {
        name: prescription.medication_name,
        dosage: prescription.dosage,
        instructions: prescription.instructions,
      },
      createdAt: new Date(prescription.created_at),
      hasImage: prescription.image_id !== null,
      imageUrl: prescription.image_id ? `/api/patients/prescriptions/${prescription.id}/image` : null,
    }

    res.status(200).json(response)
  } catch (error) {
    console.error("Error fetching prescription:", error)
    res.status(500).json({ message: "Error fetching prescription details" })
  }
}

// Create new prescription
exports.createPrescription = async (req, res) => {
  const connection = await db.getConnection()

  try {
    await connection.beginTransaction()

    const { visit_id, diagnosis, notes, medications, image_data, image_type, treatment } = req.body

    // Get patient_id from visit
    const [visits] = await connection.execute(
      `
      SELECT patient_id FROM visits WHERE id = ?
    `,
      [visit_id],
    )

    if (visits.length === 0) {
      await connection.rollback()
      return res.status(404).json({ message: "Visit not found" })
    }

    const patient_id = visits[0].patient_id

    // Create prescription
    const [result] = await connection.execute(
      `
  INSERT INTO prescriptions (patient_id, visit_id, diagnosis, notes, treatment, created_by)
  VALUES (?, ?, ?, ?, ?, ?)
`,
      [patient_id, visit_id, diagnosis, notes, treatment || null, req.userId || null],
    )

    const prescription_id = result.insertId

    // Add medications if provided
    if (medications && Array.isArray(medications)) {
      for (const med of medications) {
        await connection.execute(
          `
      INSERT INTO medications (prescription_id, name, dosage, frequency, duration)
      VALUES (?, ?, ?, ?, ?)
    `,
          [prescription_id, med.name, med.dosage, med.frequency || null, med.duration || null],
        )
      }
    }

    // Add image if provided - update to include patient_id and visit_id
    if (image_data && image_type) {
      // Convert base64 to Buffer
      const buffer = Buffer.from(image_data, "base64")

      await connection.execute(
        `
    INSERT INTO prescription_images (prescription_id, patient_id, visit_id, image_data, image_type)
    VALUES (?, ?, ?, ?, ?)
  `,
        [prescription_id, patient_id, visit_id, buffer, image_type],
      )
    }

    await connection.commit()

    res.status(201).json({
      message: "Prescription created successfully",
      prescription_id,
    })
  } catch (error) {
    await connection.rollback()
    console.error("Error creating prescription:", error)
    res.status(500).json({ message: "Failed to create prescription", error: error.message })
  } finally {
    connection.release()
  }
}

// Update prescription
exports.updatePrescription = async (req, res) => {
  try {
    const { id } = req.params
    const { diagnosis, notes, medication_name, dosage, instructions } = req.body

    // Check if prescription exists
    const existingPrescription = await db.query("SELECT * FROM prescriptions WHERE id = ?", [id])

    if (existingPrescription.length === 0) {
      return res.status(404).json({ message: "Prescription not found" })
    }

    // Start a transaction
    const connection = await db.pool.getConnection()
    await connection.beginTransaction()

    try {
      // Update prescription
      await connection.execute(
        `
        UPDATE prescriptions 
        SET diagnosis = ?, notes = ?, medication_name = ?, dosage = ?, instructions = ?
        WHERE id = ?
      `,
        [
          diagnosis || existingPrescription[0].diagnosis,
          notes !== undefined ? notes : existingPrescription[0].notes,
          medication_name || existingPrescription[0].medication_name,
          dosage || existingPrescription[0].dosage,
          instructions || existingPrescription[0].instructions,
          id,
        ],
      )

      // Handle prescription image upload
      if (req.file) {
        // Check if prescription already has an image
        const existingImage = await connection.execute("SELECT id FROM prescription_images WHERE prescription_id = ?", [
          id,
        ])

        const imageData = fs.readFileSync(req.file.path)
        const imageType = req.file.mimetype

        if (existingImage[0].length > 0) {
          // Update existing image
          await connection.execute(
            `
            UPDATE prescription_images 
            SET image_data = ?, image_type = ?
            WHERE prescription_id = ?
          `,
            [imageData, imageType, id],
          )
        } else {
          // Insert new image
          await connection.execute(
            `
            INSERT INTO prescription_images 
            (prescription_id, image_data, image_type)
            VALUES (?, ?, ?)
          `,
            [id, imageData, imageType],
          )
        }

        // Remove the temporary file
        fs.unlinkSync(req.file.path)
      }

      // Commit transaction
      await connection.commit()

      // Get the updated prescription
      const [updatedPrescription] = await connection.execute(
        `
        SELECT p.*, pi.id as image_id
        FROM prescriptions p
        LEFT JOIN prescription_images pi ON p.id = pi.prescription_id
        WHERE p.id = ?
      `,
        [id],
      )

      connection.release()

      // Format response
      const response = {
        id: id.toString(),
        patientId: updatedPrescription[0].patient_id.toString(),
        visitId: updatedPrescription[0].visit_id ? updatedPrescription[0].visit_id.toString() : null,
        diagnosis: updatedPrescription[0].diagnosis,
        notes: updatedPrescription[0].notes,
        medication: {
          name: updatedPrescription[0].medication_name,
          dosage: updatedPrescription[0].dosage,
          instructions: updatedPrescription[0].instructions,
        },
        createdAt: new Date(updatedPrescription[0].created_at),
        hasImage: updatedPrescription[0].image_id !== null,
        imageUrl: updatedPrescription[0].image_id ? `/api/patients/prescriptions/${id}/image` : null,
      }

      res.status(200).json(response)
    } catch (error) {
      // Rollback transaction on error
      await connection.rollback()
      connection.release()
      throw error
    }
  } catch (error) {
    console.error("Error updating prescription:", error)
    res.status(500).json({ message: "Error updating prescription" })
  }
}

// Delete prescription
exports.deletePrescription = async (req, res) => {
  try {
    const { id } = req.params

    // Check if prescription exists
    const existingPrescription = await db.query("SELECT * FROM prescriptions WHERE id = ?", [id])

    if (existingPrescription.length === 0) {
      return res.status(404).json({ message: "Prescription not found" })
    }

    // Delete prescription (cascade will delete related prescription_images)
    const result = await db.query("DELETE FROM prescriptions WHERE id = ?", [id])

    if (result.affectedRows === 1) {
      res.status(200).json({ message: "Prescription deleted successfully" })
    } else {
      res.status(400).json({ message: "Failed to delete prescription" })
    }
  } catch (error) {
    console.error("Error deleting prescription:", error)
    res.status(500).json({ message: "Error deleting prescription" })
  }
}

// Get prescriptions for a patient with medications
exports.getPrescriptionsForPatient = async (req, res) => {
  try {
    const patientId = req.params.patientId

    // Get all prescriptions for the patient
    const [prescriptions] = await db.execute(
      `
  SELECT p.*, v.visit_date
  FROM prescriptions p
  JOIN visits v ON p.visit_id = v.id
  WHERE p.patient_id = ?
  ORDER BY p.created_at DESC
`,
      [patientId],
    )

    // For each prescription, get its medications
    const prescriptionsWithMedications = await Promise.all(
      prescriptions.map(async (prescription) => {
        const [medications] = await db.execute(
          `
    SELECT * FROM medications
    WHERE prescription_id = ?
  `,
          [prescription.id],
        )

        // Get prescription image if exists
        const [images] = await db.execute(
          `
    SELECT * FROM prescription_images
    WHERE prescription_id = ?
    LIMIT 1
  `,
          [prescription.id],
        )

        const hasImage = images.length > 0
        let imageData = null
        let imageType = null

        if (hasImage) {
          // Convert Buffer to base64 string
          imageData = images[0].image_data.toString("base64")
          imageType = images[0].image_type
        }

        return {
          ...prescription,
          medications,
          hasImage,
          imageData,
          imageType,
          createdAt: prescription.created_at ? new Date(prescription.created_at).toISOString() : null,
          visitDate: prescription.visit_date ? new Date(prescription.visit_date).toISOString() : null,
        }
      }),
    )

    res.status(200).json(prescriptionsWithMedications)
  } catch (error) {
    console.error("Error getting prescriptions for patient:", error)
    res.status(500).json({ message: "Failed to get prescriptions", error: error.message })
  }
}

// Get medications for a prescription
exports.getMedicationsForPrescription = async (req, res) => {
  try {
    const { id } = req.params

    // Get medications
    const medications = await db.query(
      `
      SELECT * FROM medications
      WHERE prescription_id = ?
      ORDER BY id ASC
    `,
      [id],
    )

    res.status(200).json(medications)
  } catch (error) {
    console.error("Error fetching medications:", error)
    res.status(500).json({ message: "Error fetching medications" })
  }
}
