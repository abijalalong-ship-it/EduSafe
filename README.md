# EduSafe - Blockchain Education Payment Escrow System

A secure, decentralized escrow system for educational payments built on Stacks blockchain using Clarity smart contracts. EduSafe protects both students and educational institutions by holding tuition payments in escrow until course completion conditions are met.

## Overview

EduSafe creates a trustless environment for educational transactions, ensuring that students' tuition payments are protected while providing institutions with payment security upon successful course delivery.

## Smart Contracts

### 1. escrow-manager.clar
Core escrow functionality managing:
- Student payment deposits
- Escrow creation and management
- Fund release mechanisms
- Refund processing
- Institution registration
- Performance tracking

### 2. admin-manager.clar
Administrative functions for:
- School registration and verification
- Course management and setup
- Fee structure configuration
- Staff permissions management
- System settings administration
- Performance monitoring

## Key Features

### 🔒 **Secure Escrow System**
- Multi-party escrow with automated release conditions
- Cryptographic security through Stacks blockchain
- Transparent transaction history

### 📚 **Education-Focused**
- Attendance verification mechanisms
- Course completion tracking
- Academic performance integration
- Flexible payment structures

### 🤖 **Automated Operations**
- Smart contract-based fund release
- Automated refund processing
- Condition-based payments
- Performance-triggered actions

### 🛡️ **Protection & Compliance**
- Student payment protection
- Institution verification
- Dispute resolution framework
- Regulatory compliance features

## How It Works

1. **Institution Registration**: Educational institutions register and get verified
2. **Course Setup**: Schools create courses with fee structures and completion criteria
3. **Student Enrollment**: Students enroll and deposit tuition into escrow
4. **Attendance Tracking**: Schools confirm student attendance and progress
5. **Completion Verification**: Course completion triggers automatic fund release
6. **Dispute Resolution**: Built-in mechanisms for handling disputes

## Usage Flow

### For Students:
- Browse verified educational institutions
- Select courses and review fee structures
- Deposit tuition payments into secure escrow
- Attend classes and complete coursework
- Receive automatic refunds if completion criteria aren't met

### For Educational Institutions:
- Register and get verified on the platform
- Set up courses with fee structures
- Confirm student enrollments and attendance
- Receive payments upon successful course completion
- Manage refunds and disputes transparently

## Security Features

- **Immutable Contracts**: Smart contracts deployed on Stacks blockchain
- **Multi-signature Security**: Multiple verification points for fund release
- **Transparent Operations**: All transactions publicly verifiable
- **Automated Compliance**: Built-in regulatory compliance mechanisms

## Benefits

**For Students:**
- Payment security and protection
- Guaranteed refunds for non-completion
- Transparent fee structures
- Dispute resolution mechanisms

**For Institutions:**
- Guaranteed payment upon course completion
- Reduced payment disputes
- Enhanced trust and credibility
- Streamlined administrative processes

## Technology Stack

- **Blockchain**: Stacks (Bitcoin-secured)
- **Smart Contracts**: Clarity
- **Development Framework**: Clarinet
- **Testing**: TypeScript/JavaScript

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Stacks wallet for interactions

### Installation
```bash
git clone [repository-url]
cd EduSafe
npm install
```

### Testing
```bash
clarinet check
npm test
```

### Deployment
```bash
clarinet integrate
clarinet deploy --network testnet
```

## Contract Functions

### Escrow Manager
- `create-escrow`: Create new payment escrow
- `deposit-funds`: Deposit tuition payments
- `release-funds`: Release funds upon completion
- `request-refund`: Request refund with evidence
- `register-institution`: Register educational institution

### Admin Manager
- `register-school`: Register new school
- `add-course`: Create new course offering
- `set-fee-structure`: Configure payment structure
- `add-admin-user`: Add administrative users
- `update-system-settings`: Modify system parameters

## Contributing

We welcome contributions to improve EduSafe. Please follow these steps:
1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For support and questions:
- Open an issue on GitHub
- Join our community discussions
- Check the documentation wiki

---

**EduSafe**: Securing educational payments through blockchain technology 🎓⛓️
