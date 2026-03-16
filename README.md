## Overview

This smart contract allows event organizers to create, manage, and distribute vendor booth spaces as NFTs. Vendors can purchase, transfer, and manage their booth rights on-chain, ensuring transparency and preventing double-booking or disputes.

## Core Features

- **Booth Creation**: Event organizers can mint unique vendor booth NFTs with specific attributes
- **Ownership Management**: Track booth ownership and transfer rights between vendors
- **Booth Metadata**: Store booth location, dimensions, and event details on-chain
- **Access Control**: Only authorized organizers can create new booth slots
- **Secondary Market**: Vendors can resell or transfer their booth rights to others
- **Event Management**: Organize multiple events with separate booth inventories
- **Pricing Control**: Set and update booth prices per event or per booth
- **Status Tracking**: Monitor booth availability, active status, and occupancy

## Technical Details

Built with Clarity smart contract language for the Stacks blockchain. The contract uses NFTs to represent booth slots, ensuring each booth space is unique and verifiable.

## Installation

```bash
clarinet check
clarinet test
```

## Usage

Event organizers deploy the contract and create booth slots for their events. Vendors can then acquire booth rights by purchasing available slots. The NFT ownership provides proof of booth rights for the event duration.

## Contract Structure

- Booth minting and metadata storage
- Owner and operator permissions
- Transfer and marketplace functions
- Event and booth query functions
- Administrative controls for organizers
