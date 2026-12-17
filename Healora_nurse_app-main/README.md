# Healora Healthcare Backend

This is the backend server for the Healora Healthcare Management App. It provides APIs for patient management, visit tracking, and nurse authentication.

## Setup Instructions

### Prerequisites
- Node.js (v14 or higher)
- MySQL (v5.7 or higher)

### Installation

1. Clone the repository
\`\`\`bash
git clone https://github.com/yourusername/healora-backend.git
cd healora-backend
\`\`\`

2. Install dependencies
\`\`\`bash
npm install
\`\`\`

3. Create a `.env` file based on `.env.example`
\`\`\`bash
cp .env.example .env
\`\`\`

4. Update the `.env` file with your database credentials and JWT secret

5. Initialize the database
\`\`\`bash
mysql -u your_username -p < database/init.sql
\`\`\`

6. Start the server
\`\`\`bash
npm start
\`\`\`

For development with auto-reload:
\`\`\`bash
npm run dev
\`\`\`

## API Documentation

### Authentication

#### Login
- **URL**: `/api/auth/login`
- **Method**: `POST`
- **Body**:
  \`\`\`json
  {
    "email": "admin@healora.com",
    "password": "password123"
  }
  \`\`\`
- **Response**:
  \`\`\`json
  {
    "id": 1,
    "name": "Admin Nurse",
    "email": "admin@healora.com",
    "token": "jwt_token_here"
  }
  \`\`\`

### Patients

#### Get All Patients
- **URL**: `/api/patients`
- **Method**: `GET`
- **Headers**: `Authorization: Bearer your_token`

#### Get Today's Patients
- **URL**: `/api/patients/today`
- **Method**: `GET`
- **Headers**: `Authorization: Bearer your_token`

#### Search Patients
- **URL**: `/api/patients/search?query=search_term`
- **Method**: `GET`
- **Headers**: `Authorization: Bearer your_token`

#### Get Patient by ID
- **URL**: `/api/patients/:id`
- **Method**: `GET`
- **Headers**: `Authorization: Bearer your_token`

#### Create Patient
- **URL**: `/api/patients`
- **Method**: `POST`
- **Headers**: `Authorization: Bearer your_token`
- **Body**: FormData with patient details and optional images

#### Update Patient
- **URL**: `/api/patients/:id`
- **Method**: `PUT`
- **Headers**: `Authorization: Bearer your_token`
- **Body**: FormData with patient details and optional images

#### Delete Patient
- **URL**: `/api/patients/:id`
- **Method**: `DELETE`
- **Headers**: `Authorization: Bearer your_token`

### Visits

#### Get All Visits
- **URL**: `/api/visits`
- **Method**: `GET`
- **Headers**: `Authorization: Bearer your_token`

#### Get Visits by Patient ID
- **URL**: `/api/visits/patient/:patientId`
- **Method**: `GET`
- **Headers**: `Authorization: Bearer your_token`

#### Create Visit
- **URL**: `/api/visits`
- **Method**: `POST`
- **Headers**: `Authorization: Bearer your_token`
- **Body**: FormData with visit details, vitals, and optional lab reports

#### Update Visit
- **URL**: `/api/visits/:id`
- **Method**: `PUT`
- **Headers**: `Authorization: Bearer your_token`
- **Body**: FormData with visit details, vitals, and optional lab reports

#### Delete Visit
- **URL**: `/api/visits/:id`
- **Method**: `DELETE`
- **Headers**: `Authorization: Bearer your_token`

### Nurse Profile

#### Get Nurse Profile
- **URL**: `/api/nurses/profile`
- **Method**: `GET`
- **Headers**: `Authorization: Bearer your_token`

#### Update Nurse Profile
- **URL**: `/api/nurses/profile`
- **Method**: `PUT`
- **Headers**: `Authorization: Bearer your_token`
- **Body**: FormData with nurse details and optional profile image

## Integration with Flutter App

To integrate this backend with your Flutter app, use the provided `api.js` file in your Flutter project. This file contains all the necessary API calls to interact with the backend.

## Default Login Credentials

- **Email**: admin@healora.com
- **Password**: password123
