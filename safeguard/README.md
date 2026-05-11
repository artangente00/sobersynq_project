# SafeGuard Mode - Demo Setup Instructions

## Quick Start

### Option 1: View in Browser (Easiest)

The prototype is a single-file React component that can be opened directly in any modern browser.

**Files Included**:
1. `safeguard-mode.jsx` - Complete working prototype
2. `SAFEGUARD_TECHNICAL_SPEC.md` - Full technical documentation
3. `EMAIL_TO_DEV_TEAM.txt` - Email to send to development team

### Option 2: Run with Create React App

If you want to run it in a development environment:

```bash
# Create a new React app
npx create-react-app safeguard-demo
cd safeguard-demo

# Copy the component
# Replace src/App.js with safeguard-mode.jsx content

# Install dependencies (already included in CRA)
npm install lucide-react

# Start the dev server
npm start
```

### Option 3: HTML Standalone (For Quick Demo)

Create an `index.html` file with:

```html
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>SafeGuard Mode Demo</title>
  <script crossorigin src="https://unpkg.com/react@18/umd/react.production.min.js"></script>
  <script crossorigin src="https://unpkg.com/react-dom@18/umd/react-dom.production.min.js"></script>
  <script src="https://unpkg.com/@babel/standalone/babel.min.js"></script>
</head>
<body>
  <div id="root"></div>
  <script type="text/babel" src="safeguard-mode.jsx"></script>
</body>
</html>
```

Then open `index.html` in your browser.

## Demo Features

### User View
- **Status Dashboard**: See active protection status and clean time progress
- **Recovery Progress**: Visual milestone tracker (30, 90, 365 days)
- **Active Protections**: View all enabled restrictions
- **Approved Contacts**: See emergency contact list
- **Emergency Override**: Request temporary access (with waiting period)
- **Recent Activity**: View block/restriction events

### Accountability Partner View
- **User Status Overview**: Monitor user's progress and compliance
- **Pending Actions**: Approve/deny override requests
- **Configuration Controls**: Toggle restrictions on/off
- **Activity Monitor**: Full activity log with severity levels
- **Weekly Statistics**: Compliance metrics and trends

### Interactive Elements
- **View Switcher**: Toggle between User and Partner perspectives
- **Override System**: Request emergency access and see the 30-minute timer
- **Configuration Toggles**: Partners can enable/disable restrictions
- **Progressive Milestones**: Visual representation of restriction easing

## Key Features Demonstrated

1. ✅ **Comprehensive Blocking**
   - Adult content
   - Dating apps
   - Social media (optional)
   - Custom sites/apps

2. ✅ **Communication Restrictions**
   - Approved contacts only
   - Emergency contact access
   - Phone/messaging limits

3. ✅ **Time-Based Protection**
   - Night mode (6 PM - 6 AM)
   - Scheduled enhanced restrictions

4. ✅ **Progressive System**
   - 30-day milestone (Maximum → Moderate)
   - 90-day milestone (Moderate → Minimal)
   - Visual progress tracking

5. ✅ **Emergency Override**
   - 30-minute mandatory wait
   - Partner notification
   - Approval/denial workflow
   - Cancellation option

6. ✅ **Accountability Partner Dashboard**
   - Real-time monitoring
   - Remote configuration
   - Activity oversight
   - Override request management

7. ✅ **Activity Logging**
   - Severity levels (low/medium/high/critical)
   - Timestamped events
   - Type categorization
   - Full audit trail

## Using the Demo

### As a User
1. Click "User View" button at the top
2. Explore the dashboard to see active protections
3. Try requesting an emergency override
4. Watch the 30-minute countdown timer
5. Cancel or wait for partner approval

### As an Accountability Partner
1. Click "Partner View" button at the top
2. Review user's status and statistics
3. Toggle restrictions on/off
4. View the complete activity log
5. Approve or deny override requests (when pending)

### Testing the Override System
1. Switch to User View
2. Click "Request Emergency Access"
3. Observe the pending state with countdown
4. Switch to Partner View
5. See the override request alert
6. Approve or deny the request

## Technical Notes

### Technologies Used
- **React 18**: Component framework
- **Lucide React**: Icon library
- **CSS-in-JS**: Inline styles for portability
- **TypeScript**: Type definitions in documentation

### Browser Compatibility
- Chrome 90+
- Firefox 88+
- Safari 14+
- Edge 90+

### Mobile Responsive
- Fully responsive design
- Touch-friendly interface
- Optimized for phone/tablet viewing

## File Structure

```
safeguard-mode/
├── safeguard-mode.jsx           # Complete React component
├── SAFEGUARD_TECHNICAL_SPEC.md  # Full technical documentation
├── EMAIL_TO_DEV_TEAM.txt        # Email template
└── README.md                     # This file
```

## Next Steps for Development Team

1. **Review the Prototype**: Open and explore both User and Partner views
2. **Read Technical Spec**: Complete implementation guide with API endpoints, data models, etc.
3. **Identify Challenges**: Note any technical concerns or questions
4. **Platform Strategy**: Decide iOS-first vs. parallel development
5. **Sprint Planning**: Break down into 2-week development sprints

## Feature Highlights for Presentation

When demoing to stakeholders or investors:

1. Show the **clean time progress** with milestone visualization
2. Demonstrate the **emergency override system** with the countdown timer
3. Toggle between **User and Partner views** to show dual perspectives
4. Highlight the **activity monitoring** with severity-based alerts
5. Emphasize the **progressive system** that adapts to recovery progress

## Questions?

Contact: Bleu Byron (bleu@sobersynq.org)

## License

Proprietary - SOBERSYNQ, Inc.
All rights reserved.

---

**Last Updated**: January 27, 2026  
**Version**: 1.0  
**Status**: Ready for Development Team Review