# ORION-7: High-Assurance Database Architecture Template

**A secure-by-design SQL Server architecture featuring built-in Role-Based Access Control (RBAC), automated compliance triggers, and granular audit logging.**

[![Read on Medium](https://img.shields.io/badge/Medium-Read%20the%20Case%20Study-black?logo=medium)](https://medium.com/@haitam.lazaar/stop-trusting-your-app-how-to-implement-zero-trust-directly-in-sql-server-05a44b246aec)
![License](https://img.shields.io/badge/license-MIT-blue.svg)
![Status](https://img.shields.io/badge/status-stable-green.svg)

## 📋 Overview

ORION-7 is a reference architecture for mission-critical database systems where data integrity and operational security are non-negotiable. Originally designed for autonomous orbital station management, this schema demonstrates how to move security controls "left"—enforcing business logic and safety constraints directly within the database layer.

Unlike standard schemas, ORION-7 prevents invalid state transitions (e.g., unauthorized equipment usage) using stored procedure encapsulation and trigger-based compliance checks.

## 🛡️ Security Features

### 1. "Double-Lock" Validation Logic
Critical operations require a two-step verification process enforced by the Stored Procedure `SP_Validate_Critical_Request`.
- **Lock 1 (Identity):** Verifies the `EngineerID` belongs to the 'Engineer' role using a dedicated RBAC check.
- **Lock 2 (Compliance):** Automatically checks if the assigned vehicle holds the required certification (e.g., `C-X2`) before allowing critical material transport.

### 2. Tamper-Evident Audit Trails
The architecture includes a dedicated `AI_History` ledger that tracks version changes to AI kernels. This table is configured with `DENY DELETE` permissions, providing a clear chain of custody for algorithmic updates.

### 3. Granular Role-Based Access Control (RBAC)
Direct table access is abstracted. Interaction is governed through Views and Stored Procedures, ensuring that users can only interact with data relevant to their specific clearance level.

## 🏗️ Infrastructure & Deployment

To validate the portability and resilience of this architecture, the engine was migrated from a local development environment to a **distributed, heterogeneous Linux environment**.

### Network Topology
The architecture separates the Control Plane from the Data and Backup planes to minimize the blast radius of a potential breach.

![Network Architecture](docs/network-architecture.png)
*Figure 1: Distributed Architecture separating Control Plane (Windows), Data Plane (Linux), and Backup Plane (Raspberry Pi).*

### Physical Deployment Verification
The system successfully executed cross-platform transactions where a **Windows Client** triggered a backup on the **Linux Database Server**, which then encrypted and offloaded the artifact to a **Raspberry Pi NAS** via a secure SMB/CIFS tunnel.

![Physical Setup](docs/physical_setup_photo.png)
*Figure 2: The physical test bench used to validate the cross-platform backup strategy.*

## 📂 Repository Structure

```text
/secure-db-architecture-template
│
├── /docs
│   ├── ORION7_System_Architecture_Whitepaper.pdf   # Technical Whitepaper
│   ├── architecture_diagram.png                    # High-Level System Design
│   ├── network-architecture.png                    # Infrastructure Topology
│   ├── ERD-schema.png                              # Detailed Entity-Relationship Diagram
│   └── physical_setup_photo.png                    # Deployment Proof
│
├── /src
│   ├── /sql
│   │   ├── 01_schema_setup.sql          # Main DDL: Tables, Views, Stored Procs
│   │   └── 02_install_full.sql          # Deployment script (Generated)
│   └── /scripts
│       └── generate_seed_file.py        # Seed data configuration
│
├── LICENSE                              # MIT License
└── README.md                            # Documentation
```

## 🚀 Quick Start

### Prerequisites
* Microsoft SQL Server (2019 or later) / Azure SQL
* Python 3.8+ (Only required if generating custom seed data)

### Installation
1.  **Clone the repository:**
    ```bash
    git clone https://github.com/haitam-lazaar/secure-db-architecture-template.git
    ```

2.  **Deploy the Schema:**
    Open `src/sql/01_schema_setup.sql` in SSMS (SQL Server Management Studio) and execute the script. This will:
    - Create the `ORION7` database.
    - Establish all Tables, Views, and RBAC constraints.

3.  **Populate Initial Data:**
    Run the install script to load reference data (Categories, Certifications, etc.):
    ```sql
    :r src/sql/02_install_full.sql
    ```

## 🧪 Usage Examples

### 1. The "Double-Lock" Security Check
The system rejects valid transactions if safety criteria are unmet. This demonstrates the **Compliance-as-Code** engine.

```sql
-- TEST CASE: Validating a mission without 'C-X2' certification
-- EXPECTED RESULT: Failure (Error 16) due to safety violation.

DECLARE @RequestID INT = 105; -- ID of a pending request
DECLARE @EngineerID INT = 42; -- Valid Engineer ID

EXEC SP_Validate_Critical_Request 
    @RequestID = @RequestID, 
    @EngineerID = @EngineerID, 
    @MissionCode = 'MSN-2026-ALPHA', 
    @Decision = 'Validated';
    
-- OUTPUT: "MSG: CRITICAL SAFETY : Shuttle lacks C-X2 certification."
```

### 2. Volumetric Stress Testing
To simulate production load, use the included Python generator. This script generates a SQL file with thousands of synthetic records to test the performance of the `IX_Actors_IA_Kernel` filtered index.

```bash
cd src/scripts
pip install faker
python generate_seed_file.py
# This creates a new 02_install_full.sql file with fresh data
```

## 👤 Maintainer
Haitam Lazaar
- Security Engineer & Systems Architect
- https://www.linkedin.com/in/haitam-lazaar/


## 🤝 Acknowledgements

The core architecture of ORION-7 was originally prototyped by a dedicated engineering team. Special thanks to the following contributors for their work:

* **Jean Arthur AWI DETINE** - [LinkedIn Profile](https://linkedin.com/in/arthur-awi-09b930322)
* **Imane IBNELHABIB** - [LinkedIn Profile](https://linkedin.com/in/imane-ibnelhabib-55a821388)
* **Nirmine ADNANE** - [LinkedIn Profile](https://linkedin.com/in/nirmine-adnane-a00061389)


*Note: This repository represents the v1.0 refactoring of the original prototype for enterprise deployment standards.*


## 📄 License
This project is licensed under the MIT License - see the LICENSE file for details.
