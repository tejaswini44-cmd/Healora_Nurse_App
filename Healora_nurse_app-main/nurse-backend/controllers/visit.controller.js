const db = require("../config/db.config")
const fs = require("fs")
const path = require("path")
const { processBase64Image } = require("../utils/image-utils")

// Helper to get recorded_by from req.user
function getRecordedBy(req) {
  if (!req.user) {
    return "System" // Default fallback instead of null
  }
  return req.user.name || req.user.email || req.user.id || "Unknown Nurse"
}

// Create a new visit
exports.createVisit = async (req, res) => {
  const connection = await db.pool.getConnection()
  await connection.beginTransaction()

  try {
    console.log("Creating visit with body:", JSON.stringify(req.body, null, 2))
    console.log("User info:", req.user ? "Present" : "Missing")

    if (!req.body.patient_id) {
      await connection.rollback()
      connection.release()
      return res.status(400).json({ message: "Patient ID is required" })
    }

    const { patient_id, visit_date, visit_time, symptoms, vitals, lab_reports } = req.body

    // Validate patient exists
    const patientCheck = await connection.execute("SELECT patient_id FROM patients WHERE patient_id = ?", [patient_id])

    if (patientCheck[0].length === 0) {
      await connection.rollback()
      connection.release()
      return res.status(404).json({ message: `Patient with ID ${patient_id} not found` })
    }

    const currentDate = new Date().toISOString().split("T")[0] // YYYY-MM-DD
    const currentTime = new Date().toTimeString().split(" ")[0] // HH:MM:SS
    const visitDate = visit_date || currentDate
    const visitTime = visit_time || currentTime

    console.log(`Creating visit for patient: ${patient_id}, date: ${visitDate}, time: ${visitTime}`)

    // Insert visit WITHOUT symptoms (symptoms go in vitals table)
    const [visitResult] = await connection.execute(
      "INSERT INTO visits (patient_id, doctor_id, visit_date, visit_time) VALUES (?, ?, ?, ?)",
      [patient_id, 1, visitDate, visitTime], // Using doctor_id = 1 as default
    )
    const visit_id = visitResult.insertId

    console.log(`Visit created with ID: ${visit_id}`)

    // Insert vitals if provided (including symptoms)
    if (vitals || symptoms) {
      const recorded_by = getRecordedBy(req)

      // Get symptoms from either the symptoms field or vitals.symptoms
      const symptomsToStore = symptoms || (vitals && vitals.symptoms) || "No symptoms recorded"

      console.log("Inserting vitals:", vitals, "symptoms:", symptomsToStore)

      // All vitals fields are required in your schema, so provide defaults
      const vitalData = {
        heart_rate: (vitals && vitals.heart_rate) || 0,
        blood_pressure: (vitals && vitals.blood_pressure) || "0/0",
        temperature: (vitals && vitals.temperature) || 0.0,
        weight: (vitals && vitals.weight) || 0.0,
        height: (vitals && vitals.height) || 0.0,
        symptoms: symptomsToStore,
        recorded_by: recorded_by,
      }

      await connection.execute(
        "INSERT INTO vitals (patient_id, visit_id, heart_rate, blood_pressure, temperature, weight, height, symptoms, recorded_by) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)",
        [
          patient_id,
          visit_id,
          vitalData.heart_rate,
          vitalData.blood_pressure,
          vitalData.temperature,
          vitalData.weight,
          vitalData.height,
          vitalData.symptoms,
          vitalData.recorded_by,
        ],
      )

      console.log("Vitals inserted successfully with symptoms:", vitalData.symptoms)
    }

    // Handle lab reports if provided
    if (lab_reports && lab_reports.length > 0) {
      console.log(`Processing ${lab_reports.length} lab reports`)

      for (const report of lab_reports) {
        try {
          let reportData = null
          let reportName = null
          let reportType = null

          if (report.base64) {
            const result = await processBase64Image(report.base64, "lab_reports")
            reportData = result.buffer
            reportName = report.name || result.filename
            reportType = report.type || result.mimetype
          } else if (report.file_path) {
            const filePath = path.join(__dirname, "..", report.file_path)
            if (fs.existsSync(filePath)) {
              reportData = fs.readFileSync(filePath)
              reportName = path.basename(filePath)
              reportType = "application/octet-stream"
            }
          }

          if (reportData) {
            await connection.execute(
              "INSERT INTO lab_reports (patient_id, visit_id, report_name, report_data, report_type) VALUES (?, ?, ?, ?, ?)",
              [patient_id, visit_id, reportName, reportData, reportType],
            )
            console.log(`Lab report ${reportName} inserted successfully`)
          }
        } catch (error) {
          console.error("Error processing lab report:", error)
        }
      }
    }

    await connection.commit()

    // Fetch the created visit with all details
    const [createdVisit] = await connection.execute(
      `
      SELECT v.*, vt.*, p.fullname as patient_name
      FROM visits v
      LEFT JOIN vitals vt ON v.id = vt.visit_id
      LEFT JOIN patients p ON v.patient_id = p.patient_id
      WHERE v.id = ?
    `,
      [visit_id],
    )

    console.log("Visit created successfully:", visit_id)

    res.status(201).json({
      message: "Visit created successfully",
      visit_id,
      visit: createdVisit[0] || null,
    })
  } catch (error) {
    await connection.rollback()
    console.error("Error creating visit:", error)
    res.status(500).json({
      message: "Error creating visit",
      error: error.message,
      details: error.stack,
    })
  } finally {
    connection.release()
  }
}

// Get all visits
exports.getAllVisits = async (req, res) => {
  try {
    console.log("Fetching all visits")

    const visits = await db.query(`
      SELECT v.*, p.fullname AS patient_name, d.name AS doctor_name
      FROM visits v
      LEFT JOIN patients p ON v.patient_id = p.patient_id
      LEFT JOIN doctors d ON v.doctor_id = d.id
      ORDER BY v.visit_date DESC, v.visit_time DESC
    `)

    console.log(`Found ${visits.length} visits`)
    res.status(200).json(visits)
  } catch (error) {
    console.error("Error fetching visits:", error)
    res.status(500).json({ message: "Error fetching visits", error: error.message })
  }
}

// Get visits for a specific patient
exports.getVisitsByPatientId = async (req, res) => {
  try {
    const { patientId } = req.params
    console.log(`Fetching visits for patient ID: ${patientId}`)

    // First check if patient exists
    const patientCheck = await db.query("SELECT patient_id, fullname FROM patients WHERE patient_id = ?", [patientId])

    if (patientCheck.length === 0) {
      console.log(`Patient ${patientId} not found`)
      return res.status(404).json({ message: `Patient with ID ${patientId} not found` })
    }

    // Fetch visits for the patient
    const visits = await db.query(
      `
      SELECT v.*, p.fullname AS patient_name, p.patient_id
      FROM visits v
      JOIN patients p ON v.patient_id = p.patient_id
      WHERE v.patient_id = ?
      ORDER BY v.visit_date DESC, v.visit_time DESC
    `,
      [patientId],
    )

    console.log(`Found ${visits.length} visits for patient ID: ${patientId}`)

    if (visits.length === 0) {
      return res.status(200).json([])
    }

    // Process each visit to include vitals, lab reports, and prescriptions
    const processedVisits = await Promise.all(
      visits.map(async (visit) => {
        try {
          // Get vitals
          const vitals = await db.query("SELECT * FROM vitals WHERE visit_id = ?", [visit.id])

          // Get lab reports
          const labReports = await db.query("SELECT * FROM lab_reports WHERE visit_id = ?", [visit.id])

          // Get prescriptions
          const prescriptions = await db.query("SELECT * FROM prescriptions WHERE visit_id = ?", [visit.id])

          // Process prescriptions with medications
          const prescriptionsWithMedications = await Promise.all(
            prescriptions.map(async (prescription) => {
              const medications = await db.query("SELECT * FROM medications WHERE prescription_id = ?", [
                prescription.id,
              ])
              const prescriptionImages = await db.query("SELECT * FROM prescription_images WHERE prescription_id = ?", [
                prescription.id,
              ])

              return {
                ...prescription,
                medications: medications.length > 0 ? medications : null,
                hasImage: prescriptionImages.length > 0,
                imageData: prescriptionImages.length > 0 ? prescriptionImages[0].image_data.toString("base64") : null,
                imageType: prescriptionImages.length > 0 ? prescriptionImages[0].image_type : null,
              }
            }),
          )

          // Format lab reports
          const formattedLabReports = labReports.map((report) => ({
            id: report.id.toString(),
            name: report.report_name,
            date: new Date(report.uploaded_at),
            fileUrl: `/api/patients/${visit.patient_id}/lab-reports/${report.id}`,
            reportData: report.report_data ? report.report_data.toString("base64") : null,
            reportType: report.report_type,
          }))

          // Parse visit date and time
          let visitDateTime
          try {
            const visitDate = new Date(visit.visit_date)
            const timeStr = visit.visit_time || "00:00:00"
            const [hours, minutes, seconds] = timeStr.split(":").map(Number)
            visitDateTime = new Date(
              visitDate.getFullYear(),
              visitDate.getMonth(),
              visitDate.getDate(),
              hours,
              minutes,
              seconds,
            )
          } catch (e) {
            console.error(`Error parsing visit date for visit ${visit.id}: ${e}`)
            visitDateTime = new Date(visit.visit_date)
          }

          // Format vitals data
          const vitalsData =
            vitals.length > 0
              ? {
                  id: vitals[0].id.toString(),
                  patient_id: visit.patient_id.toString(),
                  visit_id: visit.id.toString(),
                  weight: vitals[0].weight ? Number.parseFloat(vitals[0].weight) : null,
                  height: vitals[0].height ? Number.parseFloat(vitals[0].height) : null,
                  temperature: vitals[0].temperature ? Number.parseFloat(vitals[0].temperature) : null,
                  bloodPressure: vitals[0].blood_pressure || null,
                  heartRate: vitals[0].heart_rate ? Number.parseInt(vitals[0].heart_rate) : null,
                  symptoms: vitals[0].symptoms || null,
                  recordedBy: vitals[0].recorded_by || null,
                  recordedAt: vitals[0].recorded_at || null,
                }
              : null

          return {
            id: visit.id.toString(),
            patient_id: visit.patient_id.toString(),
            patientId: visit.patient_id,
            patientName: visit.patient_name,
            visitDate: visitDateTime.toISOString(),
            diagnosis: prescriptionsWithMedications.length > 0 ? prescriptionsWithMedications[0].diagnosis : null,
            notes: prescriptionsWithMedications.length > 0 ? prescriptionsWithMedications[0].notes : null,
            symptoms: vitalsData ? vitalsData.symptoms : null,
            vitals: vitalsData,
            labReports: formattedLabReports.length > 0 ? formattedLabReports : null,
            prescriptions: prescriptionsWithMedications.length > 0 ? prescriptionsWithMedications : null,
          }
        } catch (error) {
          console.error(`Error processing visit ${visit.id}:`, error)
          return {
            id: visit.id.toString(),
            patient_id: visit.patient_id.toString(),
            patientId: visit.patient_id,
            visitDate: new Date(visit.visit_date).toISOString(),
            error: "Error processing visit data",
          }
        }
      }),
    )

    res.status(200).json(processedVisits)
  } catch (error) {
    console.error("Error fetching visits by patient ID:", error)
    res.status(500).json({
      message: "Error fetching visits",
      error: error.message,
    })
  }
}

// Get all visits for a patient
exports.getVisitsByPatient = async (req, res) => {
  try {
    const patientId = req.params.patientId

    // Get visits
    const visits = await db.query(
      "SELECT * FROM visits WHERE patient_id = ? ORDER BY visit_date DESC, visit_time DESC",
      [patientId],
    )

    // For each visit, get vitals and lab reports
    for (let i = 0; i < visits.length; i++) {
      const visit = visits[i]

      // Get vitals
      const vitals = await db.query("SELECT * FROM vitals WHERE visit_id = ?", [visit.id])

      if (vitals.length > 0) {
        visit.vitals = vitals[0]
      }

      // Get lab reports (metadata only, not the actual data)
      const labReports = await db.query(
        "SELECT id, report_name, report_type, uploaded_at FROM lab_reports WHERE visit_id = ?",
        [visit.id],
      )

      visit.lab_reports = labReports
    }

    res.status(200).json(visits)
  } catch (error) {
    console.error("Error getting visits:", error)
    res.status(500).json({ message: "Error getting visits", error: error.message })
  }
}

// Get visit by ID
exports.getVisitById = async (req, res) => {
  try {
    const id = req.params.id
    console.log(`Fetching visit by ID: ${id}`)

    const visits = await db.query(
      `
      SELECT v.*, p.fullname as patient_name, p.patient_id
      FROM visits v
      LEFT JOIN patients p ON v.patient_id = p.patient_id
      WHERE v.id = ?
    `,
      [id],
    )

    if (visits.length === 0) {
      return res.status(404).json({ message: "Visit not found" })
    }

    const visit = visits[0]
    const vitals = await db.query("SELECT * FROM vitals WHERE visit_id = ?", [id])
    const labReports = await db.query("SELECT * FROM lab_reports WHERE visit_id = ?", [id])
    const prescriptions = await db.query("SELECT * FROM prescriptions WHERE visit_id = ?", [id])

    res.status(200).json({
      visit,
      vitals: vitals.length > 0 ? vitals[0] : null,
      labReports,
      prescriptions,
    })
  } catch (error) {
    console.error("Error fetching visit by ID:", error)
    res.status(500).json({ message: "Error fetching visit", error: error.message })
  }
}

// Get a specific visit
exports.getVisit = async (req, res) => {
  try {
    const visitId = req.params.id

    // Get visit with vitals (symptoms are in vitals table)
    const visits = await db.query(
      `SELECT v.*, vt.symptoms, vt.heart_rate, vt.blood_pressure, vt.temperature, vt.weight, vt.height, vt.recorded_by
   FROM visits v
   LEFT JOIN vitals vt ON v.id = vt.visit_id
   WHERE v.id = ?`,
      [visitId],
    )

    if (visits.length === 0) {
      return res.status(404).json({ message: "Visit not found" })
    }

    const visit = visits[0]

    // Get vitals separately for complete data
    const vitals = await db.query("SELECT * FROM vitals WHERE visit_id = ?", [visitId])

    if (vitals.length > 0) {
      visit.vitals = vitals[0]
    }

    // Get lab reports (metadata only, not the actual data)
    const labReports = await db.query(
      "SELECT id, report_name, report_type, uploaded_at FROM lab_reports WHERE visit_id = ?",
      [visitId],
    )

    visit.lab_reports = labReports

    res.status(200).json(visit)
  } catch (error) {
    console.error("Error getting visit:", error)
    res.status(500).json({ message: "Error getting visit", error: error.message })
  }
}

// Update visit
exports.updateVisit = async (req, res) => {
  const connection = await db.pool.getConnection()
  await connection.beginTransaction()

  try {
    console.log("Updating visit with body:", JSON.stringify(req.body, null, 2))

    const id = req.params.id
    const { visit_date, visit_time, symptoms, vitals, lab_reports } = req.body
    const recorded_by = getRecordedBy(req)

    // Check if visit exists
    const [existingVisit] = await connection.execute("SELECT * FROM visits WHERE id = ?", [id])

    if (existingVisit.length === 0) {
      await connection.rollback()
      connection.release()
      return res.status(404).json({ message: "Visit not found" })
    }

    const visit = existingVisit[0]
    const patient_id = visit.patient_id

    // Update visit date/time if provided (no symptoms in visits table)
    if (visit_date || visit_time) {
      await connection.execute(
        "UPDATE visits SET visit_date = COALESCE(?, visit_date), visit_time = COALESCE(?, visit_time) WHERE id = ?",
        [visit_date || null, visit_time || null, id],
      )
      console.log("Visit basic info updated")
    }

    // Update vitals and symptoms
    if (vitals || symptoms !== undefined) {
      const [existingVitals] = await connection.execute("SELECT * FROM vitals WHERE visit_id = ?", [id])

      // Get symptoms from either the symptoms field or vitals.symptoms
      const symptomsToStore = symptoms || (vitals && vitals.symptoms) || "No symptoms recorded"

      if (existingVitals.length > 0) {
        // Update existing vitals - all fields are required, so use existing values if not provided
        const currentVitals = existingVitals[0]
        await connection.execute(
          `UPDATE vitals SET
            heart_rate = ?,
            blood_pressure = ?,
            temperature = ?,
            weight = ?,
            height = ?,
            symptoms = ?,
            recorded_by = ?
          WHERE visit_id = ?`,
          [
            (vitals && vitals.heart_rate) || currentVitals.heart_rate,
            (vitals && vitals.blood_pressure) || currentVitals.blood_pressure,
            (vitals && vitals.temperature) || currentVitals.temperature,
            (vitals && vitals.weight) || currentVitals.weight,
            (vitals && vitals.height) || currentVitals.height,
            symptomsToStore,
            recorded_by,
            id,
          ],
        )
        console.log("Vitals updated with symptoms:", symptomsToStore)
      } else {
        // Insert new vitals - provide defaults for required fields
        await connection.execute(
          "INSERT INTO vitals (patient_id, visit_id, heart_rate, blood_pressure, temperature, weight, height, symptoms, recorded_by) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)",
          [
            patient_id,
            id,
            (vitals && vitals.heart_rate) || 0,
            (vitals && vitals.blood_pressure) || "0/0",
            (vitals && vitals.temperature) || 0.0,
            (vitals && vitals.weight) || 0.0,
            (vitals && vitals.height) || 0.0,
            symptomsToStore,
            recorded_by,
          ],
        )
        console.log("New vitals inserted with symptoms:", symptomsToStore)
      }
    }

    // Handle lab reports update (add new ones)
    if (lab_reports && lab_reports.length > 0) {
      console.log(`Processing ${lab_reports.length} lab reports for update`)

      for (const report of lab_reports) {
        try {
          let reportData = null
          let reportName = null
          let reportType = null

          if (report.base64) {
            const result = await processBase64Image(report.base64, "lab_reports")
            reportData = result.buffer
            reportName = report.name || result.filename
            reportType = report.type || result.mimetype
          } else if (report.file_path) {
            const filePath = path.join(__dirname, "..", report.file_path)
            if (fs.existsSync(filePath)) {
              reportData = fs.readFileSync(filePath)
              reportName = path.basename(filePath)
              reportType = "application/octet-stream"
            }
          }

          if (reportData) {
            await connection.execute(
              "INSERT INTO lab_reports (patient_id, visit_id, report_name, report_data, report_type) VALUES (?, ?, ?, ?, ?)",
              [patient_id, id, reportName, reportData, reportType],
            )
            console.log(`Lab report ${reportName} added to visit`)
          }
        } catch (error) {
          console.error("Error processing lab report:", error)
        }
      }
    }

    await connection.commit()
    console.log("Visit updated successfully")

    res.status(200).json({
      message: "Visit updated successfully",
      visit_id: id,
    })
  } catch (error) {
    await connection.rollback()
    console.error("Error updating visit:", error)
    res.status(500).json({
      message: "Error updating visit",
      error: error.message,
    })
  } finally {
    connection.release()
  }
}

// Delete visit
exports.deleteVisit = async (req, res) => {
  const connection = await db.pool.getConnection()
  await connection.beginTransaction()

  try {
    const id = req.params.id
    console.log(`Deleting visit: ${id}`)

    // Check if visit exists
    const [existingVisit] = await connection.execute("SELECT * FROM visits WHERE id = ?", [id])

    if (existingVisit.length === 0) {
      await connection.rollback()
      connection.release()
      return res.status(404).json({ message: "Visit not found" })
    }

    // Delete related records (foreign key constraints should handle this)
    await connection.execute("DELETE FROM lab_reports WHERE visit_id = ?", [id])
    await connection.execute("DELETE FROM vitals WHERE visit_id = ?", [id])
    await connection.execute("DELETE FROM prescriptions WHERE visit_id = ?", [id])

    // Delete the visit
    const [result] = await connection.execute("DELETE FROM visits WHERE id = ?", [id])

    await connection.commit()

    if (result.affectedRows === 1) {
      console.log("Visit deleted successfully")
      res.status(200).json({ message: "Visit deleted successfully" })
    } else {
      res.status(400).json({ message: "Failed to delete visit" })
    }
  } catch (error) {
    await connection.rollback()
    console.error("Error deleting visit:", error)
    res.status(500).json({
      message: "Error deleting visit",
      error: error.message,
    })
  } finally {
    connection.release()
  }
}

// Delete lab report
exports.deleteLabReport = async (req, res) => {
  try {
    const { reportId } = req.params

    // Check if lab report exists
    const existingReport = await db.query("SELECT * FROM lab_reports WHERE id = ?", [reportId])

    if (existingReport.length === 0) {
      return res.status(404).json({ message: "Lab report not found" })
    }

    // Delete lab report
    const result = await db.query("DELETE FROM lab_reports WHERE id = ?", [reportId])

    if (result.affectedRows === 1) {
      res.status(200).json({ message: "Lab report deleted successfully" })
    } else {
      res.status(400).json({ message: "Failed to delete lab report" })
    }
  } catch (error) {
    console.error("Error deleting lab report:", error)
    res.status(500).json({ message: "Error deleting lab report" })
  }
}

// Get a lab report
exports.getLabReport = async (req, res) => {
  try {
    const reportId = req.params.id

    // Get lab report
    const reports = await db.query("SELECT * FROM lab_reports WHERE id = ?", [reportId])

    if (reports.length === 0) {
      return res.status(404).json({ message: "Lab report not found" })
    }

    const report = reports[0]

    // Set content type
    res.setHeader("Content-Type", report.report_type || "application/octet-stream")
    res.setHeader("Content-Disposition", `inline; filename="${report.report_name}"`)

    // Send the report data
    res.send(report.report_data)
  } catch (error) {
    console.error("Error getting lab report:", error)
    res.status(500).json({ message: "Error getting lab report", error: error.message })
  }
}
