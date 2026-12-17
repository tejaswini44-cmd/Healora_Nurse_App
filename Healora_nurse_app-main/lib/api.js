import axios from "axios"
import AsyncStorage from "@react-native-async-storage/async-storage"

// Create axios instance
const api = axios.create({
  baseURL: "http://10.0.2.2:5000/api", // Use 10.0.2.2 for Android emulator to access localhost
  // baseURL: 'http://localhost:5000/api', // Use this for iOS simulator
  headers: {
    "Content-Type": "application/json",
  },
})

// Add a request interceptor to add auth token to requests
api.interceptors.request.use(
  async (config) => {
    const token = await AsyncStorage.getItem("token")
    if (token) {
      config.headers.Authorization = `Bearer ${token}`
    }
    return config
  },
  (error) => {
    return Promise.reject(error)
  },
)

// Add a response interceptor to handle token expiration
api.interceptors.response.use(
  (response) => {
    return response
  },
  async (error) => {
    const originalRequest = error.config

    // If error is 401 and not already retrying
    if (error.response.status === 401 && !originalRequest._retry) {
      originalRequest._retry = true

      // Clear token and redirect to login
      await AsyncStorage.removeItem("token")
      await AsyncStorage.removeItem("user")

      // You'll need to handle navigation to login screen here
      // This depends on your navigation setup

      return Promise.reject(error)
    }

    return Promise.reject(error)
  },
)

// Auth API
export const authAPI = {
  login: async (email, password) => {
    const response = await api.post("/auth/login", { email, password })
    return response.data
  },

  verifyToken: async () => {
    const response = await api.get("/auth/verify")
    return response.data
  },

  logout: async () => {
    await api.post("/auth/logout")
    await AsyncStorage.removeItem("token")
    await AsyncStorage.removeItem("user")
  },
}

// Patient API
export const patientAPI = {
  getAllPatients: async () => {
    const response = await api.get("/patients")
    return response.data
  },

  getTodayPatients: async () => {
    const response = await api.get("/patients/today")
    return response.data
  },

  searchPatients: async (query) => {
    const response = await api.get(`/patients/search?query=${query}`)
    return response.data
  },

  getPatientById: async (id) => {
    const response = await api.get(`/patients/${id}`)
    return response.data
  },

  createPatient: async (patientData) => {
    // Create FormData for file uploads
    const formData = new FormData()

    // Add text fields
    Object.keys(patientData).forEach((key) => {
      if (key !== "profile_image" && key !== "id_proof_image") {
        formData.append(key, patientData[key])
      }
    })

    // Add image files if they exist
    if (patientData.profile_image) {
      formData.append("profile_image", {
        uri: patientData.profile_image,
        type: "image/jpeg",
        name: "profile.jpg",
      })
    }

    if (patientData.id_proof_image) {
      formData.append("id_proof_image", {
        uri: patientData.id_proof_image,
        type: "image/jpeg",
        name: "id_proof.jpg",
      })
    }

    const response = await api.post("/patients", formData, {
      headers: {
        "Content-Type": "multipart/form-data",
      },
    })

    return response.data
  },

  updatePatient: async (id, patientData) => {
    // Create FormData for file uploads
    const formData = new FormData()

    // Add text fields
    Object.keys(patientData).forEach((key) => {
      if (key !== "profile_image" && key !== "id_proof_image") {
        formData.append(key, patientData[key])
      }
    })

    // Add image files if they exist and are new (not URLs)
    if (patientData.profile_image && !patientData.profile_image.startsWith("http")) {
      formData.append("profile_image", {
        uri: patientData.profile_image,
        type: "image/jpeg",
        name: "profile.jpg",
      })
    }

    if (patientData.id_proof_image && !patientData.id_proof_image.startsWith("http")) {
      formData.append("id_proof_image", {
        uri: patientData.id_proof_image,
        type: "image/jpeg",
        name: "id_proof.jpg",
      })
    }

    const response = await api.put(`/patients/${id}`, formData, {
      headers: {
        "Content-Type": "multipart/form-data",
      },
    })

    return response.data
  },

  deletePatient: async (id) => {
    const response = await api.delete(`/patients/${id}`)
    return response.data
  },
}

// Visit API
export const visitAPI = {
  getAllVisits: async () => {
    const response = await api.get("/visits")
    return response.data
  },

  getVisitsByPatientId: async (patientId) => {
    const response = await api.get(`/visits/patient/${patientId}`)
    return response.data
  },

  getVisitById: async (id) => {
    const response = await api.get(`/visits/${id}`)
    return response.data
  },

  createVisit: async (visitData) => {
    // Create FormData for file uploads
    const formData = new FormData()

    // Add text fields
    Object.keys(visitData).forEach((key) => {
      if (key !== "lab_reports") {
        formData.append(key, visitData[key])
      }
    })

    // Add lab report files if they exist
    if (visitData.lab_reports && visitData.lab_reports.length > 0) {
      visitData.lab_reports.forEach((report, index) => {
        formData.append("lab_reports", {
          uri: report.uri,
          type: report.type || "image/jpeg",
          name: report.name || `lab_report_${index}.jpg`,
        })
      })
    }

    const response = await api.post("/visits", formData, {
      headers: {
        "Content-Type": "multipart/form-data",
      },
    })

    return response.data
  },

  updateVisit: async (id, visitData) => {
    // Create FormData for file uploads
    const formData = new FormData()

    // Add text fields
    Object.keys(visitData).forEach((key) => {
      if (key !== "lab_reports") {
        formData.append(key, visitData[key])
      }
    })

    // Add lab report files if they exist and are new (not URLs)
    if (visitData.lab_reports && visitData.lab_reports.length > 0) {
      visitData.lab_reports.forEach((report, index) => {
        if (!report.uri.startsWith("http")) {
          formData.append("lab_reports", {
            uri: report.uri,
            type: report.type || "image/jpeg",
            name: report.name || `lab_report_${index}.jpg`,
          })
        }
      })
    }

    const response = await api.put(`/visits/${id}`, formData, {
      headers: {
        "Content-Type": "multipart/form-data",
      },
    })

    return response.data
  },

  deleteVisit: async (id) => {
    const response = await api.delete(`/visits/${id}`)
    return response.data
  },
}

// Nurse API
export const nurseAPI = {
  getNurseProfile: async () => {
    const response = await api.get("/nurses/profile")
    return response.data
  },

  updateNurseProfile: async (nurseData) => {
    // Create FormData for file uploads
    const formData = new FormData()

    // Add text fields
    Object.keys(nurseData).forEach((key) => {
      if (key !== "nurse_image") {
        formData.append(key, nurseData[key])
      }
    })

    // Add image file if it exists and is new (not URL)
    if (nurseData.nurse_image && !nurseData.nurse_image.startsWith("http")) {
      formData.append("nurse_image", {
        uri: nurseData.nurse_image,
        type: "image/jpeg",
        name: "nurse_profile.jpg",
      })
    }

    const response = await api.put("/nurses/profile", formData, {
      headers: {
        "Content-Type": "multipart/form-data",
      },
    })

    return response.data
  },
}

export default api
