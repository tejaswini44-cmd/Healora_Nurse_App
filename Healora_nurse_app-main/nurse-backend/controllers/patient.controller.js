const db = require("../config/db.config")
const fs = require("fs")
const path = require("path")

// Defining methods for the patientsController
module.exports = {
  // Get all patients
  getAllPatients: async (req, res) => {
    try {
      const patientsData = await db.query(
        // patientsData is the array of rows
        "SELECT id, patient_id, fullname, age, gender, phone, email, blood_group, emergency_contact, address, created_at, updated_at, profile_image IS NOT NULL AS has_profile_image, id_proof_image IS NOT NULL AS has_id_proof_image FROM patients ORDER BY created_at DESC",
      )
      const patientsWithImageUrls = (patientsData || []).map((patient) => ({
        // Use patientsData directly
        ...patient,
        id: patient.id.toString(),
        photoUrl: patient.has_profile_image ? `/api/patients/${patient.id}/profile-image` : null,
        idProof: patient.has_id_proof_image ? `/api/patients/${patient.id}/id-proof` : null,
      }))
      res.status(200).json(patientsWithImageUrls)
    } catch (error) {
      console.error("Error fetching patients:", error)
      res.status(500).json({ message: "Error fetching patients" })
    }
  },

  // Get today's patients (patients with visits on a specific date)
  getTodayPatients: async (req, res) => {
    try {
      const targetDate = req.query.date || new Date().toISOString().split("T")[0]
      const patientsWithVisitsRows = await db.query(
        // patientsWithVisitsRows is the array of rows
        `
          SELECT 
            p.id, 
            p.patient_id,
            p.fullname, 
            p.age, 
            p.gender, 
            p.phone, 
            p.email, 
            p.blood_group, 
            p.emergency_contact, 
            p.address, 
            p.created_at, 
            p.updated_at,
            p.profile_image IS NOT NULL AS has_profile_image,
            p.id_proof_image IS NOT NULL AS has_id_proof_image,
            v.visit_time
          FROM patients p
          JOIN visits v ON p.patient_id = v.patient_id
          WHERE DATE(v.visit_date) = ?
          ORDER BY v.visit_time ASC
        `,
        [targetDate],
      )
      const patientsWithVisits = patientsWithVisitsRows || [] // patientsWithVisits is the array of rows

      if (patientsWithVisits.length === 0) {
        return res.status(200).json([])
      }
      const augmentedPatients = patientsWithVisits.map((patient) => ({
        ...patient,
        id: patient.id.toString(),
        photoUrl: patient.has_profile_image ? `/api/patients/${patient.id}/profile-image` : null,
        idProof: patient.has_id_proof_image ? `/api/patients/${patient.id}/id-proof` : null,
      }))
      res.status(200).json(augmentedPatients)
    } catch (error) {
      console.error(`Error fetching patients for date ${req.query.date}:`, error)
      res.status(500).json({ message: "Error fetching patients for the specified date" })
    }
  },

  // Search patients by name or phone
  searchPatients: async (req, res) => {
    try {
      const { query } = req.query
      if (!query) {
        return res.status(400).json({ message: "Search query is required" })
      }
      const patientsDataRows = await db.query(
        // patientsDataRows is the array of rows
        `
          SELECT id, patient_id, fullname, age, gender, phone, email, blood_group, 
                 emergency_contact, address, created_at, updated_at,
                 profile_image IS NOT NULL AS has_profile_image,
                 id_proof_image IS NOT NULL AS has_id_proof_image
          FROM patients 
          WHERE fullname LIKE ? OR phone LIKE ?
          ORDER BY fullname ASC
        `,
        [`%${query}%`, `%${query}%`],
      )
      const patientsData = patientsDataRows || [] // patientsData is the array of rows
      const augmentedPatients = patientsData.map((patient) => ({
        ...patient,
        id: patient.id.toString(),
        photoUrl: patient.has_profile_image ? `/api/patients/${patient.id}/profile-image` : null,
        idProof: patient.has_id_proof_image ? `/api/patients/${patient.id}/id-proof` : null,
      }))
      res.status(200).json(augmentedPatients)
    } catch (error) {
      console.error("Error searching patients:", error)
      res.status(500).json({ message: "Error searching patients" })
    }
  },
  findAll: (req, res) => {
    res.status(500).json({ message: "Method not implemented" })
  },
  // Get patient by ID
  getPatientById: async (req, res) => {
    try {
      const { id } = req.params
      let patientQuery
      if (id.startsWith("PAT")) {
        patientQuery =
          "SELECT id, patient_id, fullname, age, gender, phone, email, blood_group, emergency_contact, address, created_at, updated_at, profile_image IS NOT NULL as has_profile_image, id_proof_image IS NOT NULL as has_id_proof_image FROM patients WHERE patient_id = ?"
      } else {
        patientQuery =
          "SELECT id, patient_id, fullname, age, gender, phone, email, blood_group, emergency_contact, address, created_at, updated_at, profile_image IS NOT NULL as has_profile_image, id_proof_image IS NOT NULL as has_id_proof_image FROM patients WHERE id = ?"
      }
      const patientsRows = await db.query(patientQuery, [id]) // patientsRows is the array of rows
      if (!patientsRows || patientsRows.length === 0) {
        return res.status(404).json({ message: "Patient not found" })
      }
      const patientData = patientsRows[0] // Get the first (and expected only) row
      const numericPatientId = patientData.id

      const visitsRows = await db.query(
        // visitsRows is the array of rows
        `
          SELECT 
            v.id, v.patient_id AS visit_patient_string_id, v.visit_date, v.visit_time, v.created_at,
            vt.id as vital_id, vt.heart_rate, vt.blood_pressure, vt.temperature, 
            vt.weight, vt.height, vt.symptoms
          FROM visits v
          LEFT JOIN vitals vt ON v.id = vt.visit_id
          WHERE v.patient_id = ?
          ORDER BY v.visit_date DESC, v.visit_time DESC
        `,
        [patientData.patient_id],
      )
      const visits = visitsRows || []

      const labReportsRows = await db.query(
        // labReportsRows is the array of rows
        `
          SELECT lr.id, lr.report_name, lr.uploaded_at, lr.visit_id
          FROM lab_reports lr
          WHERE lr.patient_id = ? 
          ORDER BY lr.uploaded_at DESC
        `,
        [numericPatientId],
      )
      const labReports = labReportsRows || []

      const prescriptionsDataRows = await db.query(
        // prescriptionsDataRows is the array of rows
        `
          SELECT 
            p.*, pi.id as image_id, pi.image_data, pi.image_type
          FROM prescriptions p
          LEFT JOIN prescription_images pi ON p.visit_id = pi.visit_id 
          WHERE p.visit_id IN (SELECT id FROM visits WHERE patient_id = ?)
          ORDER BY p.created_at DESC
        `,
        [patientData.patient_id],
      )
      const prescriptionsData = prescriptionsDataRows || []

      const medicationsRows = await db.query(
        // medicationsRows is the array of rows
        `
          SELECT 
            m.id as medication_id, m.prescription_id, m.name as medication_name,
            m.dosage, m.frequency, m.duration
          FROM medications m
          JOIN prescriptions p ON m.prescription_id = p.id
          WHERE p.visit_id IN (SELECT id FROM visits WHERE patient_id = ?)
          ORDER BY m.id
        `,
        [patientData.patient_id],
      )
      const medications = medicationsRows || []

      const prescriptionMap = new Map()
      prescriptionsData.forEach((p) => {
        const prescriptionId = p.id.toString()
        if (!prescriptionMap.has(prescriptionId)) {
          prescriptionMap.set(prescriptionId, {
            id: prescriptionId,
            visitId: p.visit_id ? p.visit_id.toString() : null,
            diagnosis: p.diagnosis,
            notes: p.notes,
            createdAt: new Date(p.created_at),
            hasImage: p.image_id !== null,
            imageData: p.image_data ? p.image_data.toString("base64") : null,
            imageType: p.image_type,
            medications: [],
          })
        }
      })
      medications.forEach((med) => {
        const prescriptionId = med.prescription_id.toString()
        if (prescriptionMap.has(prescriptionId)) {
          prescriptionMap.get(prescriptionId).medications.push({
            id: med.medication_id.toString(),
            name: med.medication_name || "Unknown Medication",
            dosage: med.dosage,
            frequency: med.frequency,
            duration: med.duration,
          })
        }
      })
      const formattedPrescriptions = Array.from(prescriptionMap.values())
      const formattedLabReports = labReports.map((report) => ({
        id: report.id.toString(),
        name: report.report_name,
        date: new Date(report.uploaded_at),
        fileUrl: `/api/patients/${numericPatientId}/lab-reports/${report.id}`,
        visitId: report.visit_id ? report.visit_id.toString() : null,
      }))
      const labReportsByVisit = {}
      formattedLabReports.forEach((report) => {
        if (report.visitId) {
          if (!labReportsByVisit[report.visitId]) {
            labReportsByVisit[report.visitId] = []
          }
          labReportsByVisit[report.visitId].push(report)
        }
      })
      const medicalRecords = visits.map((visit) => {
        const visitPrescriptions = formattedPrescriptions.filter((p) => p.visitId === visit.id.toString())
        const visitLabReports = labReportsByVisit[visit.id.toString()] || []
        const diagnosis = visitPrescriptions.length > 0 ? visitPrescriptions[0].diagnosis : null
        const notes = visitPrescriptions.length > 0 ? visitPrescriptions[0].notes : null
        let visitDateTime
        try {
          const visitDateOnly = new Date(visit.visit_date)
          const timeStr = visit.visit_time || "00:00:00"
          const [hours, minutes, seconds] = timeStr.split(":").map(Number)
          visitDateTime = new Date(
            visitDateOnly.getFullYear(),
            visitDateOnly.getMonth(),
            visitDateOnly.getDate(),
            hours,
            minutes,
            seconds || 0,
          )
        } catch (e) {
          console.error(`Error parsing visit date for visit ${visit.id}: ${e}`)
          visitDateTime = new Date(visit.visit_date)
        }
        return {
          id: visit.id.toString(),
          patient_id: visit.visit_patient_string_id,
          visitDate: visitDateTime,
          diagnosis: diagnosis,
          notes: notes,
          vitals: {
            patient_id: numericPatientId, // This should be patientData.patient_id (string) or numericPatientId (int) depending on schema
            visit_id: visit.id,
            weight: visit.weight ? Number.parseFloat(visit.weight) : null,
            height: visit.height ? Number.parseFloat(visit.height) : null,
            temperature: visit.temperature ? Number.parseFloat(visit.temperature) : null,
            bloodPressure: visit.blood_pressure || null,
            heartRate: visit.heart_rate ? Number.parseInt(visit.heart_rate) : null,
            symptoms: visit.symptoms || null,
          },
          labReports: visitLabReports.length > 0 ? visitLabReports : null,
          prescriptions: visitPrescriptions.length > 0 ? visitPrescriptions : null,
        }
      })
      const response = {
        id: patientData.id.toString(),
        patient_id: patientData.patient_id,
        name: patientData.fullname,
        age: patientData.age,
        gender: patientData.gender,
        phoneNumber: patientData.phone,
        address: patientData.address,
        emergencyContact: patientData.emergency_contact,
        photoUrl: patientData.has_profile_image ? `/api/patients/${numericPatientId}/profile-image` : null,
        idProof: patientData.has_id_proof_image ? `/api/patients/${numericPatientId}/id-proof` : null,
        createdAt: new Date(patientData.created_at),
        bloodGroup: patientData.blood_group,
        medicalRecords: medicalRecords,
      }
      res.status(200).json(response)
    } catch (error) {
      console.error("Error fetching patient by ID:", error)
      res.status(500).json({ message: "Error fetching patient details" })
    }
  },

  getPatientProfileImage: async (req, res) => {
    try {
      const { id } = req.params
      const images = await db.query(
        // images is the array of rows
        "SELECT profile_image, profile_image_type FROM patients WHERE id = ? AND profile_image IS NOT NULL",
        [id],
      )
      if (!images || images.length === 0 || !images[0].profile_image) {
        return res.status(404).json({ message: "Profile image not found" })
      }
      const contentType = images[0].profile_image_type || "image/jpeg"
      res.setHeader("Content-Type", contentType)
      res.send(images[0].profile_image)
    } catch (error) {
      console.error("Error fetching profile image:", error)
      res.status(500).json({ message: "Error fetching profile image" })
    }
  },

  getPatientIdProof: async (req, res) => {
    try {
      const { id } = req.params
      const images = await db.query(
        // images is the array of rows
        "SELECT id_proof_image, id_proof_image_type FROM patients WHERE id = ? AND id_proof_image IS NOT NULL",
        [id],
      )
      if (!images || images.length === 0 || !images[0].id_proof_image) {
        return res.status(404).json({ message: "ID proof image not found" })
      }
      const contentType = images[0].id_proof_image_type || "image/jpeg"
      res.setHeader("Content-Type", contentType)
      res.send(images[0].id_proof_image)
    } catch (error) {
      console.error("Error fetching ID proof image:", error)
      res.status(500).json({ message: "Error fetching ID proof image" })
    }
  },

  getLabReport: async (req, res) => {
    try {
      const { reportId } = req.params
      const reports = await db.query("SELECT report_data, report_type FROM lab_reports WHERE id = ?", [reportId]) // reports is array of rows
      if (!reports || reports.length === 0 || !reports[0].report_data) {
        return res.status(404).json({ message: "Lab report not found" })
      }
      const contentType = reports[0].report_type || "application/octet-stream"
      res.setHeader("Content-Type", contentType)
      res.send(reports[0].report_data)
    } catch (error) {
      console.error("Error fetching lab report:", error)
      res.status(500).json({ message: "Error fetching lab report" })
    }
  },

  getPrescriptionImage: async (req, res) => {
    try {
      const { prescriptionId } = req.params
      const images = await db.query("SELECT image_data, image_type FROM prescription_images WHERE id = ?", [
        // images is array of rows
        prescriptionId,
      ])
      if (!images || images.length === 0 || !images[0].image_data) {
        return res.status(404).json({ message: "Prescription image not found" })
      }
      const contentType = images[0].image_type || "image/jpeg"
      res.setHeader("Content-Type", contentType)
      res.send(images[0].image_data)
    } catch (error) {
      console.error("Error fetching prescription image:", error)
      res.status(500).json({ message: "Error fetching prescription image" })
    }
  },
  findById: (req, res) => {
    res.status(500).json({ message: "Method not implemented" })
  },

  createPatient: async (req, res) => {
    console.log("Attempting to create patient (corrected logic)...")
    let newPatientIdForError = "being generated" // For error message if ID generation fails early
    try {
      const { fullname, age, gender, phone, email, blood_group, emergency_contact, address } = req.body
      if (!fullname || !gender || !phone) {
        return res.status(400).json({ message: "Name, gender and phone are required" })
      }

      console.log("Querying for MAX patient_id suffix...")
      const maxIdResultArray = await db.query(
        // maxIdResultArray is the array of rows, e.g. [{ last_number: '3' }]
        "SELECT MAX(CAST(SUBSTRING(patient_id, 4) AS UNSIGNED)) AS last_number FROM patients WHERE patient_id LIKE 'PAT%'",
      )
      console.log("Raw result array from MAX patient_id query:", JSON.stringify(maxIdResultArray, null, 2))

      let newIdNumber = 1
      if (maxIdResultArray && maxIdResultArray.length > 0) {
        const maxIdRow = maxIdResultArray[0] // maxIdRow is the object { last_number: '3' } or { last_number: null }
        console.log("First row object from MAX query:", JSON.stringify(maxIdRow, null, 2))

        if (maxIdRow && maxIdRow.last_number !== null && !isNaN(Number(maxIdRow.last_number))) {
          const lastNumberFromDb = maxIdRow.last_number
          console.log("Value of last_number from DB:", lastNumberFromDb)
          newIdNumber = Number.parseInt(lastNumberFromDb, 10) + 1
          console.log("Successfully parsed last_number. Next ID number will be:", newIdNumber)
        } else {
          console.log("last_number in first row was null or NaN. Defaulting next ID number to 1.")
          if (maxIdRow) console.log("Content of maxIdRow.last_number:", maxIdRow.last_number)
        }
      } else {
        console.log("Query for MAX patient_id returned no rows or an empty array. Defaulting next ID number to 1.")
      }

      const newPatientId = `PAT${newIdNumber.toString().padStart(6, "0")}`
      newPatientIdForError = newPatientId // Update for potential error message
      console.log(`Generated next patient_id for insert: ${newPatientId}`)

      let profile_image_blob = null
      let profile_image_type = null
      let id_proof_image_blob = null
      let id_proof_image_type = null
      if (req.files) {
        if (req.files.profile_image && req.files.profile_image.length > 0) {
          const file = req.files.profile_image[0]
          profile_image_blob = fs.readFileSync(file.path)
          profile_image_type = file.mimetype
          fs.unlinkSync(file.path)
        }
        if (req.files.id_proof_image && req.files.id_proof_image.length > 0) {
          const file = req.files.id_proof_image[0]
          id_proof_image_blob = fs.readFileSync(file.path)
          id_proof_image_type = file.mimetype
          fs.unlinkSync(file.path)
        }
      }

      console.log(`Attempting to INSERT with patient_id: ${newPatientId}`)
      const insertOkPacket = await db.query(
        // insertOkPacket is the OkPacket object
        `
          INSERT INTO patients 
          (patient_id, fullname, age, gender, phone, email, blood_group, emergency_contact, address, profile_image, profile_image_type, id_proof_image, id_proof_image_type)
          VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        `,
        [
          newPatientId,
          fullname,
          age || null,
          gender,
          phone,
          email || null,
          blood_group || null,
          emergency_contact || null,
          address || null,
          profile_image_blob,
          profile_image_type,
          id_proof_image_blob,
          id_proof_image_type,
        ],
      )
      console.log("Insert OkPacket object:", JSON.stringify(insertOkPacket, null, 2))

      const newNumericId = insertOkPacket.insertId // Access insertId directly from OkPacket
      if (newNumericId) {
        const newPatientRows = await db.query(
          // newPatientRows is the array of rows
          "SELECT id, patient_id, fullname, age, gender, phone, email, blood_group, emergency_contact, address, created_at, updated_at FROM patients WHERE id = ?",
          [newNumericId],
        )
        if (newPatientRows && newPatientRows.length > 0) {
          const newPatient = newPatientRows[0] // Get the first (and only) row
          res.status(201).json({
            ...newPatient,
            id: newPatient.id.toString(),
            photoUrl: profile_image_blob ? `/api/patients/${newPatient.id}/profile-image` : null,
            idProof: id_proof_image_blob ? `/api/patients/${newPatient.id}/id-proof` : null,
          })
        } else {
          console.error("Failed to fetch newly created patient with numeric id:", newNumericId)
          res.status(500).json({ message: "Patient created but failed to retrieve details" })
        }
      } else {
        res.status(400).json({ message: "Failed to create patient, insertId not found in DB response" })
      }
    } catch (error) {
      console.error("Error in createPatient function:", error)
      if (error.code === "ER_DUP_ENTRY" && error.sqlMessage && error.sqlMessage.includes("patients.patient_id")) {
        return res.status(409).json({
          message: `Conflict: Patient ID ${error.sqlMessage.match(/'(PAT\d+)'/)?.[1] || newPatientIdForError} already exists.`,
          errorDetail: error.sqlMessage,
        })
      }
      res.status(500).json({ message: "Error creating patient", errorDetails: error.message })
    }
  },
  create: (req, res) => {
    res.status(500).json({ message: "Method not implemented" })
  },

  updatePatient: async (req, res) => {
    try {
      const { id } = req.params
      const { fullname, age, gender, phone, email, blood_group, emergency_contact, address } = req.body
      const existingPatientRows = await db.query("SELECT * FROM patients WHERE id = ?", [id]) // existingPatientRows is array of rows
      if (!existingPatientRows || existingPatientRows.length === 0) {
        return res.status(404).json({ message: "Patient not found" })
      }
      const existingPatient = existingPatientRows[0] // Get the first row

      let profile_image_blob = existingPatient.profile_image
      let profile_image_type = existingPatient.profile_image_type
      let id_proof_image_blob = existingPatient.id_proof_image
      let id_proof_image_type = existingPatient.id_proof_image_type

      if (req.files) {
        if (req.files.profile_image && req.files.profile_image.length > 0) {
          const file = req.files.profile_image[0]
          profile_image_blob = fs.readFileSync(file.path)
          profile_image_type = file.mimetype
          fs.unlinkSync(file.path)
        }
        if (req.files.id_proof_image && req.files.id_proof_image.length > 0) {
          const file = req.files.id_proof_image[0]
          id_proof_image_blob = fs.readFileSync(file.path)
          id_proof_image_type = file.mimetype
          fs.unlinkSync(file.path)
        }
      }

      const updateResultOkPacket = await db.query(
        // updateResultOkPacket is OkPacket
        `
          UPDATE patients 
          SET fullname = ?, age = ?, gender = ?, phone = ?, email = ?, 
              blood_group = ?, emergency_contact = ?, address = ?, 
              profile_image = ?, profile_image_type = ?, 
              id_proof_image = ?, id_proof_image_type = ?,
              updated_at = CURRENT_TIMESTAMP
          WHERE id = ?
        `,
        [
          fullname || existingPatient.fullname,
          age !== undefined ? age : existingPatient.age,
          gender || existingPatient.gender,
          phone || existingPatient.phone,
          email !== undefined ? email : existingPatient.email,
          blood_group !== undefined ? blood_group : existingPatient.blood_group,
          emergency_contact !== undefined ? emergency_contact : existingPatient.emergency_contact,
          address !== undefined ? address : existingPatient.address,
          profile_image_blob,
          profile_image_type,
          id_proof_image_blob,
          id_proof_image_type,
          id,
        ],
      )

      if (updateResultOkPacket.affectedRows === 1) {
        const updatedPatientRows = await db.query(
          // updatedPatientRows is array of rows
          "SELECT id, patient_id, fullname, age, gender, phone, email, blood_group, emergency_contact, address, created_at, updated_at FROM patients WHERE id = ?",
          [id],
        )
        if (updatedPatientRows && updatedPatientRows.length > 0) {
          const updatedPatient = updatedPatientRows[0] // Get the first row
          res.status(200).json({
            ...updatedPatient,
            id: updatedPatient.id.toString(),
            photoUrl: profile_image_blob ? `/api/patients/${updatedPatient.id}/profile-image` : null,
            idProof: id_proof_image_blob ? `/api/patients/${updatedPatient.id}/id-proof` : null,
          })
        } else {
          res.status(404).json({ message: "Patient data not found after update." })
        }
      } else if (updateResultOkPacket.affectedRows === 0 && updateResultOkPacket.changedRows === 0) {
        const updatedPatientRowsUnchanged = await db.query(
          // updatedPatientRowsUnchanged is array of rows
          "SELECT id, patient_id, fullname, age, gender, phone, email, blood_group, emergency_contact, address, created_at, updated_at FROM patients WHERE id = ?",
          [id],
        )
        if (updatedPatientRowsUnchanged && updatedPatientRowsUnchanged.length > 0) {
          const updatedPatient = updatedPatientRowsUnchanged[0] // Get the first row
          res.status(200).json({
            message: "No changes detected in patient data.",
            patient: {
              ...updatedPatient,
              id: updatedPatient.id.toString(),
              photoUrl: profile_image_blob ? `/api/patients/${updatedPatient.id}/profile-image` : null,
              idProof: id_proof_image_blob ? `/api/patients/${updatedPatient.id}/id-proof` : null,
            },
          })
        } else {
          res.status(404).json({ message: "Patient not found for update (no changes)." })
        }
      } else {
        res.status(400).json({ message: "Failed to update patient or no changes made" })
      }
    } catch (error) {
      console.error("Error updating patient:", error)
      res.status(500).json({ message: "Error updating patient" })
    }
  },
  update: (req, res) => {
    res.status(500).json({ message: "Method not implemented" })
  },

  deletePatient: async (req, res) => {
    try {
      const { id } = req.params
      const resultOkPacket = await db.query("DELETE FROM patients WHERE id = ?", [id]) // resultOkPacket is OkPacket
      if (resultOkPacket.affectedRows === 1) {
        res.status(200).json({ message: "Patient deleted successfully" })
      } else {
        res.status(404).json({ message: "Patient not found or already deleted" })
      }
    } catch (error) {
      console.error("Error deleting patient:", error)
      if (error.code === "ER_ROW_IS_REFERENCED_2") {
        return res.status(400).json({
          message:
            "Cannot delete patient with existing visits. Please delete visits first or set up cascading deletes.",l
        })
      }
      res.status(500).json({ message: "Error deleting patient" })
    }
  },
  remove: (req, res) => {
    res.status(500).json({ message: "Method not implemented" })
  },
}
