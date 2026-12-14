🏠 StayHub - Project Documentation & Status

StayHub is a comprehensive property rental and accommodation booking platform (similar to Airbnb) built with Flutter, designed using a clean Feature-First Architecture.

This document outlines the actual progress achieved in the project, clearly distinguishing between completed features integrated with APIs/Logic and pages built solely as User Interfaces (UI) or currently in early development.

🛠️ Tech Stack & Core Setup

Based on pubspec.yaml and the core structure (lib/core):

Framework: Flutter (Dart)

Architecture: Feature-based folder structure (core + features)

Localization: Full multi-language support (English & Arabic) with dynamic RTL/LTR directionality (lib/core/localization/app_locale.dart)

Theming: Unified color palette and custom theme system (app_colors.dart, app_theme.dart)

Networking & Storage: dio for REST API requests and flutter_secure_storage for encrypted session persistence

Shared Components: Reusable UI widgets (property_card.dart, compare_dock.dart, status_badge.dart, stayhub_logo.dart)

📊 Feature Completion Status

1. Authentication & Session Management — ✅ Completed (API + Storage + UI)

A complete login, registration, and persistent session flow connected to the backend Identity Service:

Files:

auth_service.dart: Handles /auth/register, /auth/login, /auth/refresh, and standardized API error parsing.

auth_storage.dart: Securely stores JWT access tokens, refresh tokens, user data, and "Remember Me" state.

login_screen.dart & signup_screen.dart: Fully functional and validated UI screens wired to the auth layer.

2. Listings, Search & Property Details — ✅ Completed (API + Models + UI)

Fully integrated data models and API services for browsing, filtering, and inspecting properties:

Files:

listing_models.dart: Comprehensive data models for listings, locations (governorates/areas), categories, amenities, photos, and reviews.

listings_api_service.dart: Full REST API integration for fetching locations, categories, listing details, and managing listing lifecycles.

search_results_screen.dart: Advanced search and filtering screen (by governorate, area, category, max nightly price, and sorting).

property_details_screen.dart: Detailed property view featuring a photo gallery, capacity specs, amenities, and booking navigation.

3. Host Verification (KYC) — ✅ Completed (API + Models + Full Flow UI)

A complete end-to-end verification workflow for hosts to submit identity documents and for admins to review them:

Files:

host_verification_form_model.dart: Form validation model for host identity data and document uploads.

host_verification_form_screen.dart: Multipart upload screen for ID front, ID back, and selfie photo, including automated AI face-match submission.

pending_screen.dart: Real-time verification status checker with live refresh and face-match result summary.

admin_verification_list_screen.dart & admin_verification_detail_screen.dart: Admin dashboard screens to filter requests, inspect protected ID images, view AI face-match similarity scores, and approve/reject/request clarification.

4. Host Dashboard & Listing Management — ✅ Completed (API + Multi-step Wizard UI)

Connected to ListingsApiService to allow verified hosts to manage their portfolio and publish properties:

Files:

host_dashboard_screen.dart: Displays host portfolio stats, status filters (DRAFT, PENDING_REVIEW, NEEDS_CHANGES, PUBLISHED), and admin review history.

create_edit_listing_screen.dart: 3-step creation/editing wizard covering property details/location/amenities, photo uploads (with cover selection), and AI smart pricing suggestions before submitting for review.

5. Admin Listing Review Panel — ✅ Completed (API + UI)

Files: admin_panel_screen.dart

Status: Connected to the admin endpoints (/admin/listings) to filter submitted properties by status, inspect full property details and photos, and submit moderation decisions (APPROVED, NEEDS_CHANGES, REJECTED) with notes.

6. Home Screen — 🟡 Advanced UI (Partially Mocked)

Files: home_screen.dart

Status: Fully designed responsive layout (mobile, tablet, and desktop views) with session-aware navigation, role detection (CUSTOMER vs ADMIN), and host status checks. However, the featured properties and categories displayed on the home feed currently rely on static mock data and need to be wired to a live published listings endpoint.

7. Booking & Checkout — 🔴 Prototype / Incomplete (UI Only)

Files: checkout_screen.dart

Status: Basic UI skeleton containing hardcoded dates, static fee calculations, mock card inputs, and placeholder snackbars for direct host calls/WhatsApp. Lacks real date selection, availability checks, payment gateway integration, and backend booking API calls.

8. AI Chatbot Assistant — 🔴 Prototype / Incomplete (UI Widget Only)

Files: ai_chatbot_widget.dart

Status: Floating action button and bottom-sheet chat interface with preset prompt chips. Currently returns hardcoded sample responses and is not yet connected to a live RAG/LLM backend endpoint.

📁 Project Structure

lib/
├── core/
│   ├── localization/      # Multi-language controller (EN / AR)
│   ├── theme/             # AppColors & Material 3 ThemeData
│   └── widgets/           # Reusable widgets (PropertyCard, CompareDock, StatusBadge, Logo)
├── features/
│   ├── Home/              # Main landing screen & session/role routing (partially mocked feed)
│   ├── admin/             # Admin listing moderation panel (API integrated)
│   ├── ai_chatbot/        # AI assistant chat widget (UI prototype only)
│   ├── auth/              # Login, Signup, JWT & Secure Storage (Completed)
│   ├── booking/           # Checkout & payment screen (UI prototype only)
│   ├── host_dashboard/    # Host portfolio & 3-step listing wizard (API integrated)
│   ├── host_verification/ # End-to-end Host KYC & Admin review flow (API integrated)
│   └── listings/          # Search, filters, property details & API services (Completed)
└── main.dart              # App entry point & session bootstrapper


🎯 Recommended Next Steps

Connect Live Home Feed: Replace the static featuredProperties list in home_screen.dart with real published listings from the backend.

Build Booking & Payment Flow: Implement a BookingService, real date-range pickers, dynamic price/fee calculations, and payment integration in checkout_screen.dart.

Integrate AI Chatbot Backend: Connect ai_chatbot_widget.dart to the RAG/AI API endpoint to provide real-time property recommendations and policy answers.

Forgot Password Flow: Implement password recovery screens and endpoints linked from login_screen.dart.