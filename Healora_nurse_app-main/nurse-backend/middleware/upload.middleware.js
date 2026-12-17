const multer = require("multer")
const path = require("path")
const fs = require("fs")

// Create uploads directory if it doesn't exist
const uploadDir = path.join(__dirname, "../uploads")
if (!fs.existsSync(uploadDir)) {
  fs.mkdirSync(uploadDir, { recursive: true })
}

// Configure storage
const storage = multer.diskStorage({
  destination: (req, file, cb) => {
    cb(null, uploadDir)
  },
  filename: (req, file, cb) => {
    // Create unique filename with original extension
    const uniqueSuffix = Date.now() + "-" + Math.round(Math.random() * 1e9)
    const ext = path.extname(file.originalname)
    cb(null, file.fieldname + "-" + uniqueSuffix + ext)
  },
})

// File filter
const fileFilter = (req, file, cb) => {
  // Check mime type first
  if (
    file.mimetype === "image/jpeg" ||
    file.mimetype === "image/png" ||
    file.mimetype === "image/jpg" ||
    file.mimetype === "application/pdf" ||
    file.mimetype === "image/gif" ||
    file.mimetype === "image/webp" ||
    file.mimetype === "image/bmp" ||
    file.mimetype === "image/tiff"
  ) {
    cb(null, true)
  }
  // For octet-stream, check file extension
  else if (file.mimetype === "application/octet-stream") {
    // Get file extension from original filename
    const fileExtension = file.originalname.split(".").pop().toLowerCase()
    const allowedExtensions = ["jpg", "jpeg", "png", "pdf", "gif", "webp", "bmp", "tiff"]

    if (allowedExtensions.includes(fileExtension)) {
      cb(null, true)
    } else {
      const error = new Error(
        `Unsupported file extension: ${fileExtension}. Only JPEG, PNG, GIF, WebP, BMP, TIFF, and PDF are allowed.`,
      )
      error.code = "UNSUPPORTED_FILE_TYPE"
      cb(error, false)
    }
  } else {
    // Create a more descriptive error
    const error = new Error(
      `Unsupported file format: ${file.mimetype}. Only JPEG, PNG, GIF, WebP, BMP, TIFF, and PDF are allowed.`,
    )
    error.code = "UNSUPPORTED_FILE_TYPE"
    cb(error, false)
  }
}

// Create multer instance
const upload = multer({
  storage: storage,
  fileFilter: fileFilter,
  limits: {
    fileSize: 10 * 1024 * 1024, // 10MB limit
  },
})

module.exports = upload
