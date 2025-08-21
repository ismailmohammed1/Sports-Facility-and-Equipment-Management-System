# Sports Facility and Equipment Management System

A comprehensive Clarity smart contract system for managing sports facilities, equipment, and community access.

## Overview

This system provides a decentralized solution for:
- **Facility Management**: Schedule bookings, track availability, and coordinate maintenance
- **Equipment Tracking**: Inventory management with safety inspection requirements
- **Transparent Pricing**: Dynamic pricing across multiple venues with community access
- **Event Coordination**: Tournament management and event scheduling
- **Community Programs**: Youth program development and access management

## Smart Contracts

### 1. Facility Management (`facility-management.clar`)
- Facility registration and management
- Booking system with time slot management
- Maintenance scheduling and tracking
- Availability queries and updates

### 2. Equipment Inventory (`equipment-inventory.clar`)
- Equipment registration and categorization
- Safety inspection tracking and requirements
- Availability and condition monitoring
- Maintenance history and scheduling

### 3. Pricing System (`pricing-system.clar`)
- Dynamic pricing based on demand and facility type
- Community discount programs
- Seasonal pricing adjustments
- Revenue tracking and distribution

### 4. Event Coordinator (`event-coordinator.clar`)
- Tournament and event creation
- Participant registration and management
- Resource allocation and scheduling
- Results tracking and leaderboards

### 5. Community Access (`community-access.clar`)
- User registration and verification
- Youth program enrollment
- Access level management
- Community benefit tracking

## Key Features

- **Decentralized Governance**: Community-driven facility management
- **Transparent Operations**: All bookings, pricing, and availability on-chain
- **Safety First**: Mandatory equipment inspections and facility maintenance
- **Community Focus**: Special programs for youth and community development
- **Scalable Architecture**: Support for multiple facilities and equipment types

## Getting Started

1. Install dependencies: `npm install`
2. Run tests: `npm test`
3. Deploy contracts using Clarinet
4. Configure facility and equipment data
5. Set initial pricing and access policies

## Testing

The system includes comprehensive tests using Vitest covering:
- Contract deployment and initialization
- Facility booking and management workflows
- Equipment tracking and inspection cycles
- Pricing calculations and community discounts
- Event creation and participant management
