const jwt = require("jsonwebtoken")

exports.verifyToken = (req, res, next) => {
  // Get token from header
  const authHeader = req.headers.authorization
  const token = authHeader && authHeader.split(" ")[1] // Bearer TOKEN

  if (!token) {
    return res.status(401).json({ message: "No token provided" })
  }

  try {
    // Verify token
    const decoded = jwt.verify(token, process.env.JWT_SECRET || "healora-secret-key")

    // Add user info to request
    req.user = decoded

    next()
  } catch (error) {
    return res.status(401).json({ message: "Invalid or expired token" })
  }
}
