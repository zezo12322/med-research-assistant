> Historical project notes: feature status and security claims below may be outdated. Use [the current README](README.md) and [privacy limitations](docs/PRIVACY.md) for verified scope.

# TODO List / قائمة المهام المتبقية

## 🚀 High Priority / أولوية عالية

### Core Features / الميزات الأساسية

- [ ] **Form Builder Screen** - شاشة بناء النماذج الديناميكية
  - [ ] Add field UI (drag & drop or list)
  - [ ] Edit field properties
  - [ ] Reorder fields
  - [ ] Delete fields
  - [ ] Save form configuration

- [ ] **Data Entry Screen** - شاشة إدخال البيانات
  - [ ] Dynamic form rendering based on field types
  - [ ] Text field widget
  - [ ] Number field widget with validation
  - [ ] Date picker widget
  - [ ] Dropdown widget
  - [ ] Boolean (Yes/No) widget
  - [ ] Image picker widget (camera + gallery)
  - [ ] Form validation
  - [ ] Save entry to database

- [ ] **CSV Export Feature** - ميزة التصدير
  - [ ] Generate CSV from project data
  - [ ] Include all fields as columns
  - [ ] Handle different field types properly
  - [ ] Save to device storage
  - [ ] Share via share_plus
  - [ ] Progress indicator during export

- [ ] **Entries List Screen** - شاشة قائمة البيانات
  - [ ] Display all entries for a project
  - [ ] Show entry preview
  - [ ] Edit existing entry
  - [ ] Delete entry
  - [ ] Search/filter entries

## 📱 UI/UX Improvements / تحسينات الواجهة

- [ ] Add animations and transitions
- [ ] Improve loading states
- [ ] Add empty states with illustrations
- [ ] Implement pull-to-refresh
- [ ] Add confirmation dialogs
- [ ] Improve error messages
- [ ] Add success feedback (snackbars/toasts)
- [ ] Dark mode support
- [ ] Arabic RTL support
- [ ] Splash screen
- [ ] App icon

## 🔐 Security Enhancements / تحسينات الأمان

- [ ] Implement auto-lock after inactivity
- [ ] Add "Forgot PIN" recovery mechanism
- [ ] Encrypt image files
- [ ] Secure data deletion
- [ ] Add session timeout
- [ ] Implement app-level encryption for sensitive fields
- [ ] Add audit log for data changes

## 📊 Data Management / إدارة البيانات

- [ ] Implement data backup to encrypted file
- [ ] Add data restore functionality
- [ ] Implement data import from CSV
- [ ] Add data validation rules
- [ ] Implement calculated fields
- [ ] Add data statistics dashboard
- [ ] Export to multiple formats (Excel, JSON)

## 🌐 Advanced Features / ميزات متقدمة

- [ ] Multi-language support (Arabic + English)
- [ ] Cloud sync (optional, with encryption)
- - [ ] Firebase/Supabase integration
  - [ ] End-to-end encryption
  - [ ] Conflict resolution
- [ ] Image compression before storage
- [ ] Offline image upload queue
- [ ] Advanced search and filters
- [ ] Data visualization (charts/graphs)
- [ ] Project templates
- [ ] Bulk data import
- [ ] Field dependencies (conditional fields)
- [ ] Data versioning

## 🧪 Testing / الاختبار

- [ ] Write unit tests for repositories
- [ ] Write widget tests for screens
- [ ] Write integration tests
- [ ] Test on multiple Android versions
- [ ] Test on multiple iOS versions
- [ ] Test biometric authentication
- [ ] Test offline functionality
- [ ] Test CSV export with large datasets
- [ ] Performance testing

## 📝 Documentation / التوثيق

- [ ] Add inline code documentation
- [ ] Create user manual (PDF)
- [ ] Create video tutorial
- [ ] Add screenshots to README
- [ ] Document API/data structure
- [ ] Create contribution guidelines
- [ ] Add code of conduct

## 🐛 Bug Fixes / إصلاح الأخطاء

- [ ] Test and fix memory leaks
- [ ] Fix image loading performance
- [ ] Handle edge cases in form validation
- [ ] Fix navigation stack issues
- [ ] Handle database errors gracefully

## 🎨 Design / التصميم

- [ ] Create app icon (Android + iOS)
- [ ] Design splash screen
- [ ] Create onboarding screens
- [ ] Design empty states
- [ ] Create loading animations
- [ ] Design error states

## 🚢 Deployment / النشر

- [ ] Setup CI/CD (GitHub Actions)
- [ ] Configure app signing (Android)
- [ ] Setup TestFlight (iOS)
- [ ] Prepare Play Store listing
- [ ] Prepare App Store listing
- [ ] Create promotional materials
- [ ] Write release notes

## 📈 Analytics & Monitoring / التحليلات والمراقبة

- [ ] Add anonymous usage analytics (optional)
- [ ] Implement crash reporting
- [ ] Add performance monitoring
- [ ] Track feature usage

## ♿ Accessibility / إمكانية الوصول

- [ ] Add screen reader support
- [ ] Improve contrast ratios
- [ ] Add haptic feedback
- [ ] Support larger text sizes
- [ ] Add keyboard shortcuts

## 🔄 Future Considerations / اعتبارات مستقبلية

- [ ] Desktop support (Windows, macOS, Linux)
- [ ] Web version
- [ ] Collaboration features (multiple users)
- [ ] Role-based access control
- [ ] Integration with hospital systems (HL7/FHIR)
- [ ] AI-powered data validation
- [ ] OCR for document scanning
- [ ] Voice input for data entry

---

## Notes / ملاحظات

**Priority Order:**
1. Complete core features (Form Builder, Data Entry, CSV Export)
2. Polish UI/UX
3. Add security enhancements
4. Implement testing
5. Add advanced features

**Development Timeline:**
- Phase 1 (Week 1-2): Core features
- Phase 2 (Week 3): UI/UX polish
- Phase 3 (Week 4): Testing & bug fixes
- Phase 4 (Week 5): Deployment preparation

---

**Last Updated:** 2024
