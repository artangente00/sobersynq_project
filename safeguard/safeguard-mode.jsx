import React, { useState, useEffect } from 'react';
import { Shield, Lock, Unlock, Clock, User, AlertTriangle, Check, X, Phone, Globe, Smartphone, TrendingUp, Bell, Settings, Calendar, Eye, EyeOff } from 'lucide-react';

// Demo Data Store
const DEMO_USERS = {
  user: {
    id: 'user_001',
    name: 'Jordan Martinez',
    cleanDays: 45,
    addiction: 'substance',
    accountabilityPartner: {
      name: 'Sarah Chen',
      phone: '+1 (555) 123-4567',
      email: 'sarah.chen@example.com'
    }
  },
  partner: {
    id: 'partner_001',
    name: 'Sarah Chen',
    role: 'Sponsor'
  }
};

const SafeGuardMode = () => {
  // View Mode: 'user' or 'partner'
  const [viewMode, setViewMode] = useState('user');
  const [user, setUser] = useState(DEMO_USERS.user);
  
  // SafeGuard Configuration
  const [config, setConfig] = useState({
    enabled: true,
    blockAdultContent: true,
    blockDatingApps: true,
    blockSocialMedia: false,
    restrictCalls: true,
    restrictMessaging: true,
    preventAppInstall: true,
    scheduleEnabled: true,
    scheduleStart: '22:00',
    scheduleEnd: '06:00',
    approvedContacts: [
      { id: 1, name: 'Sarah Chen (Sponsor)', phone: '+1 (555) 123-4567', relationship: 'Sponsor' },
      { id: 2, name: 'Dr. Michael Ross', phone: '+1 (555) 234-5678', relationship: 'Therapist' },
      { id: 3, name: 'Mom', phone: '+1 (555) 345-6789', relationship: 'Family' },
      { id: 4, name: 'AA Hotline', phone: '1-800-555-0199', relationship: 'Support' }
    ],
    blockedCategories: ['adult', 'dating', 'gambling', 'drug-related'],
    customBlockedSites: [
      'tinder.com',
      'grindr.com',
      'bumble.com',
      'pornhub.com',
      'xvideos.com'
    ]
  });

  // Activity Log
  const [activityLog, setActivityLog] = useState([
    { id: 1, timestamp: new Date(Date.now() - 3600000), type: 'block', action: 'Blocked access to dating app', severity: 'high' },
    { id: 2, timestamp: new Date(Date.now() - 7200000), type: 'block', action: 'Blocked adult website', severity: 'high' },
    { id: 3, timestamp: new Date(Date.now() - 10800000), type: 'restrict', action: 'Call restricted: Unknown number', severity: 'medium' },
    { id: 4, timestamp: new Date(Date.now() - 14400000), type: 'allow', action: 'Call approved: Mom', severity: 'low' },
    { id: 5, timestamp: new Date(Date.now() - 86400000), type: 'override_request', action: 'Emergency override requested', severity: 'critical' }
  ]);

  // Override Request State
  const [overrideRequest, setOverrideRequest] = useState(null);
  const [overrideWaitTime, setOverrideWaitTime] = useState(0);

  // Statistics
  const [stats, setStats] = useState({
    blocksToday: 12,
    blocksThisWeek: 67,
    complianceRate: 98.5,
    avgDailyBlocks: 9.6,
    lastBypassAttempt: new Date(Date.now() - 86400000)
  });

  // Progressive Restriction Levels based on clean time
  const getRestrictionLevel = (cleanDays) => {
    if (cleanDays < 30) return 'maximum';
    if (cleanDays < 90) return 'moderate';
    return 'minimal';
  };

  const restrictionLevel = getRestrictionLevel(user.cleanDays);

  // Handle Override Request
  const requestOverride = (reason) => {
    const request = {
      id: Date.now(),
      reason,
      timestamp: new Date(),
      status: 'pending',
      waitMinutes: 30
    };
    setOverrideRequest(request);
    setOverrideWaitTime(30 * 60); // 30 minutes in seconds
    
    // Notify accountability partner
    addActivity('override_request', `Override requested: ${reason}`, 'critical');
  };

  // Add Activity Log Entry
  const addActivity = (type, action, severity) => {
    const newActivity = {
      id: Date.now(),
      timestamp: new Date(),
      type,
      action,
      severity
    };
    setActivityLog(prev => [newActivity, ...prev]);
  };

  // Timer for override wait period
  useEffect(() => {
    if (overrideWaitTime > 0) {
      const timer = setInterval(() => {
        setOverrideWaitTime(prev => {
          if (prev <= 1) {
            clearInterval(timer);
            return 0;
          }
          return prev - 1;
        });
      }, 1000);
      return () => clearInterval(timer);
    }
  }, [overrideWaitTime]);

  // Format time remaining
  const formatTimeRemaining = (seconds) => {
    const mins = Math.floor(seconds / 60);
    const secs = seconds % 60;
    return `${mins}:${secs.toString().padStart(2, '0')}`;
  };

  // Toggle configuration setting
  const toggleConfig = (key) => {
    if (viewMode === 'partner') {
      setConfig(prev => ({ ...prev, [key]: !prev[key] }));
      addActivity('config_change', `${key} ${!config[key] ? 'enabled' : 'disabled'} by accountability partner`, 'medium');
    }
  };

  // Render User Dashboard
  const renderUserDashboard = () => (
    <div className="space-y-6">
      {/* Status Header */}
      <div className="status-card protected">
        <div className="status-header">
          <div className="status-icon-wrapper">
            <Shield className="status-icon" />
          </div>
          <div>
            <h2 className="status-title">SafeGuard Active</h2>
            <p className="status-subtitle">Protected for {user.cleanDays} days</p>
          </div>
        </div>
        <div className="restriction-level">
          <span className={`restriction-badge ${restrictionLevel}`}>
            {restrictionLevel.toUpperCase()} PROTECTION
          </span>
        </div>
      </div>

      {/* Clean Time Progress */}
      <div className="card">
        <div className="card-header">
          <Calendar className="icon" />
          <h3>Recovery Progress</h3>
        </div>
        <div className="progress-section">
          <div className="milestone-track">
            <div className={`milestone ${user.cleanDays >= 30 ? 'completed' : 'active'}`}>
              <div className="milestone-number">30</div>
              <div className="milestone-label">Days</div>
              {user.cleanDays >= 30 && <Check className="check-icon" />}
            </div>
            <div className={`milestone-line ${user.cleanDays >= 30 ? 'completed' : ''}`} />
            <div className={`milestone ${user.cleanDays >= 90 ? 'completed' : user.cleanDays >= 30 ? 'active' : ''}`}>
              <div className="milestone-number">90</div>
              <div className="milestone-label">Days</div>
              {user.cleanDays >= 90 && <Check className="check-icon" />}
            </div>
            <div className={`milestone-line ${user.cleanDays >= 90 ? 'completed' : ''}`} />
            <div className={`milestone ${user.cleanDays >= 365 ? 'completed' : user.cleanDays >= 90 ? 'active' : ''}`}>
              <div className="milestone-number">365</div>
              <div className="milestone-label">Days</div>
              {user.cleanDays >= 365 && <Check className="check-icon" />}
            </div>
          </div>
          <div className="progress-info">
            <p>Next milestone in <strong>{user.cleanDays < 30 ? 30 - user.cleanDays : user.cleanDays < 90 ? 90 - user.cleanDays : 365 - user.cleanDays}</strong> days</p>
            <p className="progress-note">Restrictions automatically ease as you reach milestones</p>
          </div>
        </div>
      </div>

      {/* Active Restrictions */}
      <div className="card">
        <div className="card-header">
          <Lock className="icon" />
          <h3>Active Protections</h3>
        </div>
        <div className="restrictions-list">
          {config.blockAdultContent && (
            <div className="restriction-item active">
              <div className="restriction-icon">🔞</div>
              <div className="restriction-details">
                <div className="restriction-name">Adult Content Blocked</div>
                <div className="restriction-desc">Websites and apps filtered</div>
              </div>
              <Lock className="lock-icon" />
            </div>
          )}
          {config.blockDatingApps && (
            <div className="restriction-item active">
              <div className="restriction-icon">💕</div>
              <div className="restriction-details">
                <div className="restriction-name">Dating Apps Blocked</div>
                <div className="restriction-desc">All dating platforms restricted</div>
              </div>
              <Lock className="lock-icon" />
            </div>
          )}
          {config.restrictCalls && (
            <div className="restriction-item active">
              <div className="restriction-icon">📞</div>
              <div className="restriction-details">
                <div className="restriction-name">Call Restrictions</div>
                <div className="restriction-desc">{config.approvedContacts.length} approved contacts only</div>
              </div>
              <Lock className="lock-icon" />
            </div>
          )}
          {config.scheduleEnabled && (
            <div className="restriction-item active">
              <div className="restriction-icon">🌙</div>
              <div className="restriction-details">
                <div className="restriction-name">Night Protection</div>
                <div className="restriction-desc">{config.scheduleStart} - {config.scheduleEnd} enhanced mode</div>
              </div>
              <Lock className="lock-icon" />
            </div>
          )}
        </div>
      </div>

      {/* Approved Contacts */}
      <div className="card">
        <div className="card-header">
          <Phone className="icon" />
          <h3>Approved Contacts</h3>
        </div>
        <div className="contacts-list">
          {config.approvedContacts.map(contact => (
            <div key={contact.id} className="contact-item">
              <div className="contact-avatar">{contact.name.charAt(0)}</div>
              <div className="contact-info">
                <div className="contact-name">{contact.name}</div>
                <div className="contact-relationship">{contact.relationship}</div>
              </div>
              <a href={`tel:${contact.phone}`} className="call-button">
                <Phone size={16} />
              </a>
            </div>
          ))}
        </div>
      </div>

      {/* Emergency Override */}
      <div className="card emergency">
        <div className="card-header">
          <AlertTriangle className="icon" />
          <h3>Emergency Override</h3>
        </div>
        {!overrideRequest ? (
          <div className="emergency-content">
            <p className="emergency-warning">
              Request temporary access to restricted content. Your accountability partner will be notified immediately.
            </p>
            <button 
              className="override-button"
              onClick={() => requestOverride('Emergency medical need')}
            >
              Request Emergency Access
            </button>
          </div>
        ) : (
          <div className="override-pending">
            <div className="override-status">
              <Clock className="clock-icon" />
              <div>
                <div className="override-title">Waiting Period Active</div>
                <div className="override-time">{formatTimeRemaining(overrideWaitTime)}</div>
              </div>
            </div>
            <p className="override-message">
              Your accountability partner has been notified. You must wait {formatTimeRemaining(overrideWaitTime)} before access can be granted.
            </p>
            <button 
              className="cancel-button"
              onClick={() => {
                setOverrideRequest(null);
                setOverrideWaitTime(0);
                addActivity('override_cancelled', 'Override request cancelled by user', 'medium');
              }}
            >
              Cancel Request
            </button>
          </div>
        )}
      </div>

      {/* Recent Activity */}
      <div className="card">
        <div className="card-header">
          <Bell className="icon" />
          <h3>Recent Activity</h3>
        </div>
        <div className="activity-list">
          {activityLog.slice(0, 5).map(log => (
            <div key={log.id} className={`activity-item severity-${log.severity}`}>
              <div className="activity-time">
                {log.timestamp.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })}
              </div>
              <div className="activity-details">
                <div className="activity-action">{log.action}</div>
                <div className="activity-type">{log.type.replace('_', ' ')}</div>
              </div>
              <div className={`activity-badge ${log.severity}`}>
                {log.severity}
              </div>
            </div>
          ))}
        </div>
      </div>
    </div>
  );

  // Render Accountability Partner Dashboard
  const renderPartnerDashboard = () => (
    <div className="space-y-6">
      {/* Partner Header */}
      <div className="status-card partner">
        <div className="status-header">
          <div className="status-icon-wrapper partner">
            <User className="status-icon" />
          </div>
          <div>
            <h2 className="status-title">Accountability Partner</h2>
            <p className="status-subtitle">Managing {user.name}'s SafeGuard</p>
          </div>
        </div>
      </div>

      {/* User Status Overview */}
      <div className="card">
        <div className="card-header">
          <TrendingUp className="icon" />
          <h3>User Status</h3>
        </div>
        <div className="stats-grid">
          <div className="stat-item">
            <div className="stat-value">{user.cleanDays}</div>
            <div className="stat-label">Clean Days</div>
          </div>
          <div className="stat-item">
            <div className="stat-value">{stats.blocksToday}</div>
            <div className="stat-label">Blocks Today</div>
          </div>
          <div className="stat-item">
            <div className="stat-value">{stats.complianceRate}%</div>
            <div className="stat-label">Compliance</div>
          </div>
          <div className="stat-item">
            <div className="stat-value">{restrictionLevel}</div>
            <div className="stat-label">Protection Level</div>
          </div>
        </div>
      </div>

      {/* Pending Actions */}
      {overrideRequest && (
        <div className="card alert">
          <div className="card-header">
            <AlertTriangle className="icon alert" />
            <h3>Override Request Pending</h3>
          </div>
          <div className="override-request">
            <div className="request-details">
              <div className="request-info">
                <strong>Reason:</strong> {overrideRequest.reason}
              </div>
              <div className="request-info">
                <strong>Requested:</strong> {overrideRequest.timestamp.toLocaleTimeString()}
              </div>
              <div className="request-info">
                <strong>Wait Time:</strong> {formatTimeRemaining(overrideWaitTime)} remaining
              </div>
            </div>
            <div className="request-actions">
              <button 
                className="approve-button"
                onClick={() => {
                  setOverrideRequest({ ...overrideRequest, status: 'approved' });
                  addActivity('override_approved', 'Override approved by accountability partner', 'high');
                  setTimeout(() => setOverrideRequest(null), 3000);
                }}
                disabled={overrideWaitTime > 0}
              >
                <Check size={16} />
                Approve Access
              </button>
              <button 
                className="deny-button"
                onClick={() => {
                  setOverrideRequest(null);
                  setOverrideWaitTime(0);
                  addActivity('override_denied', 'Override denied by accountability partner', 'high');
                }}
              >
                <X size={16} />
                Deny Request
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Configuration Controls */}
      <div className="card">
        <div className="card-header">
          <Settings className="icon" />
          <h3>Protection Configuration</h3>
        </div>
        <div className="config-controls">
          <div className="config-item">
            <div className="config-info">
              <div className="config-name">Block Adult Content</div>
              <div className="config-desc">Websites, apps, and streaming services</div>
            </div>
            <button 
              className={`toggle-button ${config.blockAdultContent ? 'active' : ''}`}
              onClick={() => toggleConfig('blockAdultContent')}
            >
              {config.blockAdultContent ? <Lock size={20} /> : <Unlock size={20} />}
            </button>
          </div>
          <div className="config-item">
            <div className="config-info">
              <div className="config-name">Block Dating Apps</div>
              <div className="config-desc">Tinder, Grindr, Bumble, etc.</div>
            </div>
            <button 
              className={`toggle-button ${config.blockDatingApps ? 'active' : ''}`}
              onClick={() => toggleConfig('blockDatingApps')}
            >
              {config.blockDatingApps ? <Lock size={20} /> : <Unlock size={20} />}
            </button>
          </div>
          <div className="config-item">
            <div className="config-info">
              <div className="config-name">Block Social Media</div>
              <div className="config-desc">Instagram, Snapchat, Facebook, etc.</div>
            </div>
            <button 
              className={`toggle-button ${config.blockSocialMedia ? 'active' : ''}`}
              onClick={() => toggleConfig('blockSocialMedia')}
            >
              {config.blockSocialMedia ? <Lock size={20} /> : <Unlock size={20} />}
            </button>
          </div>
          <div className="config-item">
            <div className="config-info">
              <div className="config-name">Restrict Phone Calls</div>
              <div className="config-desc">Only approved contacts can call/be called</div>
            </div>
            <button 
              className={`toggle-button ${config.restrictCalls ? 'active' : ''}`}
              onClick={() => toggleConfig('restrictCalls')}
            >
              {config.restrictCalls ? <Lock size={20} /> : <Unlock size={20} />}
            </button>
          </div>
          <div className="config-item">
            <div className="config-info">
              <div className="config-name">Restrict Messaging</div>
              <div className="config-desc">Only approved contacts for SMS/messaging</div>
            </div>
            <button 
              className={`toggle-button ${config.restrictMessaging ? 'active' : ''}`}
              onClick={() => toggleConfig('restrictMessaging')}
            >
              {config.restrictMessaging ? <Lock size={20} /> : <Unlock size={20} />}
            </button>
          </div>
          <div className="config-item">
            <div className="config-info">
              <div className="config-name">Prevent App Installation</div>
              <div className="config-desc">Block downloading new apps</div>
            </div>
            <button 
              className={`toggle-button ${config.preventAppInstall ? 'active' : ''}`}
              onClick={() => toggleConfig('preventAppInstall')}
            >
              {config.preventAppInstall ? <Lock size={20} /> : <Unlock size={20} />}
            </button>
          </div>
          <div className="config-item">
            <div className="config-info">
              <div className="config-name">Night Protection Schedule</div>
              <div className="config-desc">{config.scheduleStart} - {config.scheduleEnd} enhanced restrictions</div>
            </div>
            <button 
              className={`toggle-button ${config.scheduleEnabled ? 'active' : ''}`}
              onClick={() => toggleConfig('scheduleEnabled')}
            >
              {config.scheduleEnabled ? <Lock size={20} /> : <Unlock size={20} />}
            </button>
          </div>
        </div>
      </div>

      {/* Activity Monitor */}
      <div className="card">
        <div className="card-header">
          <Eye className="icon" />
          <h3>Activity Monitor</h3>
        </div>
        <div className="activity-list partner">
          {activityLog.map(log => (
            <div key={log.id} className={`activity-item severity-${log.severity}`}>
              <div className="activity-timestamp">
                {log.timestamp.toLocaleDateString()} {log.timestamp.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })}
              </div>
              <div className="activity-details">
                <div className="activity-action">{log.action}</div>
                <div className="activity-type">{log.type.replace('_', ' ')}</div>
              </div>
              <div className={`activity-badge ${log.severity}`}>
                {log.severity}
              </div>
            </div>
          ))}
        </div>
      </div>

      {/* Weekly Stats */}
      <div className="card">
        <div className="card-header">
          <TrendingUp className="icon" />
          <h3>Weekly Statistics</h3>
        </div>
        <div className="stats-detailed">
          <div className="stat-row">
            <span>Total Blocks This Week</span>
            <strong>{stats.blocksThisWeek}</strong>
          </div>
          <div className="stat-row">
            <span>Average Daily Blocks</span>
            <strong>{stats.avgDailyBlocks}</strong>
          </div>
          <div className="stat-row">
            <span>Compliance Rate</span>
            <strong>{stats.complianceRate}%</strong>
          </div>
          <div className="stat-row">
            <span>Last Bypass Attempt</span>
            <strong>{stats.lastBypassAttempt.toLocaleDateString()}</strong>
          </div>
        </div>
      </div>
    </div>
  );

  return (
    <div className="app-container">
      {/* App Header */}
      <header className="app-header">
        <div className="header-content">
          <div className="logo">
            <Shield className="logo-icon" />
            <span className="logo-text">SafeGuard Mode</span>
          </div>
          <div className="view-switcher">
            <button 
              className={`view-button ${viewMode === 'user' ? 'active' : ''}`}
              onClick={() => setViewMode('user')}
            >
              <Smartphone size={18} />
              User View
            </button>
            <button 
              className={`view-button ${viewMode === 'partner' ? 'active' : ''}`}
              onClick={() => setViewMode('partner')}
            >
              <User size={18} />
              Partner View
            </button>
          </div>
        </div>
      </header>

      {/* Main Content */}
      <main className="main-content">
        <div className="content-wrapper">
          {viewMode === 'user' ? renderUserDashboard() : renderPartnerDashboard()}
        </div>
      </main>

      <style>{`
        * {
          margin: 0;
          padding: 0;
          box-sizing: border-box;
        }

        .app-container {
          min-height: 100vh;
          background: linear-gradient(135deg, #0f0c29 0%, #302b63 50%, #24243e 100%);
          font-family: 'Inter', -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif;
          color: #ffffff;
        }

        .app-header {
          background: rgba(15, 12, 41, 0.9);
          backdrop-filter: blur(20px);
          border-bottom: 1px solid rgba(255, 255, 255, 0.1);
          padding: 1.5rem 0;
          position: sticky;
          top: 0;
          z-index: 100;
        }

        .header-content {
          max-width: 1200px;
          margin: 0 auto;
          padding: 0 2rem;
          display: flex;
          justify-content: space-between;
          align-items: center;
        }

        .logo {
          display: flex;
          align-items: center;
          gap: 0.75rem;
        }

        .logo-icon {
          width: 32px;
          height: 32px;
          color: #00d4ff;
          filter: drop-shadow(0 0 10px rgba(0, 212, 255, 0.5));
        }

        .logo-text {
          font-size: 1.5rem;
          font-weight: 700;
          background: linear-gradient(135deg, #00d4ff, #7b2ff7);
          -webkit-background-clip: text;
          -webkit-text-fill-color: transparent;
          background-clip: text;
        }

        .view-switcher {
          display: flex;
          gap: 0.5rem;
          background: rgba(255, 255, 255, 0.05);
          padding: 0.25rem;
          border-radius: 12px;
        }

        .view-button {
          display: flex;
          align-items: center;
          gap: 0.5rem;
          padding: 0.75rem 1.5rem;
          background: transparent;
          border: none;
          color: rgba(255, 255, 255, 0.6);
          border-radius: 8px;
          cursor: pointer;
          transition: all 0.3s ease;
          font-size: 0.95rem;
          font-weight: 500;
        }

        .view-button:hover {
          background: rgba(255, 255, 255, 0.1);
          color: rgba(255, 255, 255, 0.9);
        }

        .view-button.active {
          background: linear-gradient(135deg, #00d4ff, #7b2ff7);
          color: white;
          box-shadow: 0 4px 15px rgba(0, 212, 255, 0.3);
        }

        .main-content {
          padding: 3rem 0;
        }

        .content-wrapper {
          max-width: 1200px;
          margin: 0 auto;
          padding: 0 2rem;
        }

        .space-y-6 > * + * {
          margin-top: 1.5rem;
        }

        .card {
          background: rgba(255, 255, 255, 0.05);
          backdrop-filter: blur(10px);
          border: 1px solid rgba(255, 255, 255, 0.1);
          border-radius: 16px;
          padding: 1.5rem;
          transition: all 0.3s ease;
        }

        .card:hover {
          background: rgba(255, 255, 255, 0.08);
          border-color: rgba(255, 255, 255, 0.2);
          transform: translateY(-2px);
        }

        .card.emergency {
          background: rgba(239, 68, 68, 0.1);
          border-color: rgba(239, 68, 68, 0.3);
        }

        .card.alert {
          background: rgba(251, 191, 36, 0.1);
          border-color: rgba(251, 191, 36, 0.3);
        }

        .card-header {
          display: flex;
          align-items: center;
          gap: 0.75rem;
          margin-bottom: 1.5rem;
        }

        .card-header .icon {
          width: 24px;
          height: 24px;
          color: #00d4ff;
        }

        .card-header .icon.alert {
          color: #fbbf24;
        }

        .card-header h3 {
          font-size: 1.25rem;
          font-weight: 600;
        }

        .status-card {
          background: linear-gradient(135deg, rgba(0, 212, 255, 0.1), rgba(123, 47, 247, 0.1));
          border: 2px solid rgba(0, 212, 255, 0.3);
          border-radius: 20px;
          padding: 2rem;
          box-shadow: 0 8px 32px rgba(0, 212, 255, 0.2);
        }

        .status-card.partner {
          background: linear-gradient(135deg, rgba(34, 197, 94, 0.1), rgba(16, 185, 129, 0.1));
          border-color: rgba(34, 197, 94, 0.3);
          box-shadow: 0 8px 32px rgba(34, 197, 94, 0.2);
        }

        .status-header {
          display: flex;
          align-items: center;
          gap: 1.5rem;
          margin-bottom: 1rem;
        }

        .status-icon-wrapper {
          width: 64px;
          height: 64px;
          background: linear-gradient(135deg, #00d4ff, #7b2ff7);
          border-radius: 16px;
          display: flex;
          align-items: center;
          justify-content: center;
          box-shadow: 0 4px 20px rgba(0, 212, 255, 0.4);
        }

        .status-icon-wrapper.partner {
          background: linear-gradient(135deg, #22c55e, #10b981);
          box-shadow: 0 4px 20px rgba(34, 197, 94, 0.4);
        }

        .status-icon {
          width: 36px;
          height: 36px;
          color: white;
        }

        .status-title {
          font-size: 1.75rem;
          font-weight: 700;
          margin-bottom: 0.25rem;
        }

        .status-subtitle {
          font-size: 1rem;
          color: rgba(255, 255, 255, 0.7);
        }

        .restriction-level {
          margin-top: 1rem;
        }

        .restriction-badge {
          display: inline-block;
          padding: 0.5rem 1rem;
          border-radius: 8px;
          font-size: 0.875rem;
          font-weight: 600;
          letter-spacing: 0.05em;
        }

        .restriction-badge.maximum {
          background: rgba(239, 68, 68, 0.2);
          color: #fca5a5;
          border: 1px solid rgba(239, 68, 68, 0.4);
        }

        .restriction-badge.moderate {
          background: rgba(251, 191, 36, 0.2);
          color: #fcd34d;
          border: 1px solid rgba(251, 191, 36, 0.4);
        }

        .restriction-badge.minimal {
          background: rgba(34, 197, 94, 0.2);
          color: #86efac;
          border: 1px solid rgba(34, 197, 94, 0.4);
        }

        .progress-section {
          padding: 1rem 0;
        }

        .milestone-track {
          display: flex;
          align-items: center;
          justify-content: space-between;
          margin-bottom: 2rem;
          padding: 0 2rem;
        }

        .milestone {
          position: relative;
          display: flex;
          flex-direction: column;
          align-items: center;
          gap: 0.5rem;
        }

        .milestone-number {
          width: 60px;
          height: 60px;
          border-radius: 50%;
          background: rgba(255, 255, 255, 0.1);
          border: 2px solid rgba(255, 255, 255, 0.3);
          display: flex;
          align-items: center;
          justify-content: center;
          font-size: 1.25rem;
          font-weight: 700;
          transition: all 0.3s ease;
        }

        .milestone.active .milestone-number {
          background: linear-gradient(135deg, #00d4ff, #7b2ff7);
          border-color: #00d4ff;
          box-shadow: 0 4px 20px rgba(0, 212, 255, 0.4);
          animation: pulse 2s infinite;
        }

        .milestone.completed .milestone-number {
          background: linear-gradient(135deg, #22c55e, #10b981);
          border-color: #22c55e;
        }

        .milestone-label {
          font-size: 0.875rem;
          color: rgba(255, 255, 255, 0.7);
        }

        .check-icon {
          position: absolute;
          top: -5px;
          right: -5px;
          width: 24px;
          height: 24px;
          background: #22c55e;
          border-radius: 50%;
          color: white;
          padding: 4px;
        }

        .milestone-line {
          flex: 1;
          height: 2px;
          background: rgba(255, 255, 255, 0.2);
          margin: 0 1rem;
          transition: all 0.3s ease;
        }

        .milestone-line.completed {
          background: linear-gradient(90deg, #22c55e, #10b981);
        }

        @keyframes pulse {
          0%, 100% {
            transform: scale(1);
          }
          50% {
            transform: scale(1.05);
          }
        }

        .progress-info {
          text-align: center;
          padding: 1rem;
          background: rgba(255, 255, 255, 0.05);
          border-radius: 12px;
        }

        .progress-info p {
          margin-bottom: 0.5rem;
        }

        .progress-info strong {
          color: #00d4ff;
        }

        .progress-note {
          font-size: 0.875rem;
          color: rgba(255, 255, 255, 0.6);
        }

        .restrictions-list {
          display: grid;
          gap: 1rem;
        }

        .restriction-item {
          display: flex;
          align-items: center;
          gap: 1rem;
          padding: 1rem;
          background: rgba(255, 255, 255, 0.05);
          border-radius: 12px;
          border: 1px solid rgba(255, 255, 255, 0.1);
          transition: all 0.2s ease;
        }

        .restriction-item:hover {
          background: rgba(255, 255, 255, 0.08);
          border-color: rgba(255, 255, 255, 0.2);
        }

        .restriction-icon {
          font-size: 2rem;
          width: 48px;
          height: 48px;
          display: flex;
          align-items: center;
          justify-content: center;
          background: rgba(255, 255, 255, 0.1);
          border-radius: 10px;
        }

        .restriction-details {
          flex: 1;
        }

        .restriction-name {
          font-weight: 600;
          margin-bottom: 0.25rem;
        }

        .restriction-desc {
          font-size: 0.875rem;
          color: rgba(255, 255, 255, 0.6);
        }

        .lock-icon {
          width: 20px;
          height: 20px;
          color: #00d4ff;
        }

        .contacts-list {
          display: grid;
          gap: 0.75rem;
        }

        .contact-item {
          display: flex;
          align-items: center;
          gap: 1rem;
          padding: 1rem;
          background: rgba(255, 255, 255, 0.05);
          border-radius: 12px;
          transition: all 0.2s ease;
        }

        .contact-item:hover {
          background: rgba(255, 255, 255, 0.08);
        }

        .contact-avatar {
          width: 48px;
          height: 48px;
          border-radius: 50%;
          background: linear-gradient(135deg, #00d4ff, #7b2ff7);
          display: flex;
          align-items: center;
          justify-content: center;
          font-weight: 700;
          font-size: 1.25rem;
        }

        .contact-info {
          flex: 1;
        }

        .contact-name {
          font-weight: 600;
          margin-bottom: 0.25rem;
        }

        .contact-relationship {
          font-size: 0.875rem;
          color: rgba(255, 255, 255, 0.6);
        }

        .call-button {
          width: 40px;
          height: 40px;
          border-radius: 50%;
          background: linear-gradient(135deg, #22c55e, #10b981);
          display: flex;
          align-items: center;
          justify-content: center;
          color: white;
          text-decoration: none;
          transition: all 0.2s ease;
        }

        .call-button:hover {
          transform: scale(1.1);
          box-shadow: 0 4px 15px rgba(34, 197, 94, 0.4);
        }

        .emergency-content {
          text-align: center;
          padding: 1rem;
        }

        .emergency-warning {
          margin-bottom: 1.5rem;
          color: rgba(255, 255, 255, 0.8);
        }

        .override-button {
          width: 100%;
          padding: 1rem;
          background: linear-gradient(135deg, #ef4444, #dc2626);
          border: none;
          border-radius: 12px;
          color: white;
          font-weight: 600;
          font-size: 1rem;
          cursor: pointer;
          transition: all 0.3s ease;
        }

        .override-button:hover {
          transform: translateY(-2px);
          box-shadow: 0 8px 25px rgba(239, 68, 68, 0.4);
        }

        .override-pending {
          text-align: center;
        }

        .override-status {
          display: flex;
          align-items: center;
          justify-content: center;
          gap: 1rem;
          padding: 1.5rem;
          background: rgba(251, 191, 36, 0.1);
          border-radius: 12px;
          margin-bottom: 1rem;
        }

        .clock-icon {
          width: 48px;
          height: 48px;
          color: #fbbf24;
          animation: rotate 2s linear infinite;
        }

        @keyframes rotate {
          from {
            transform: rotate(0deg);
          }
          to {
            transform: rotate(360deg);
          }
        }

        .override-title {
          font-weight: 600;
          margin-bottom: 0.5rem;
        }

        .override-time {
          font-size: 1.5rem;
          font-weight: 700;
          color: #fbbf24;
        }

        .override-message {
          margin-bottom: 1.5rem;
          color: rgba(255, 255, 255, 0.8);
        }

        .cancel-button {
          padding: 0.75rem 2rem;
          background: rgba(255, 255, 255, 0.1);
          border: 1px solid rgba(255, 255, 255, 0.2);
          border-radius: 8px;
          color: white;
          font-weight: 500;
          cursor: pointer;
          transition: all 0.2s ease;
        }

        .cancel-button:hover {
          background: rgba(255, 255, 255, 0.15);
          border-color: rgba(255, 255, 255, 0.3);
        }

        .activity-list {
          display: grid;
          gap: 0.75rem;
        }

        .activity-list.partner {
          max-height: 400px;
          overflow-y: auto;
        }

        .activity-item {
          display: flex;
          align-items: center;
          gap: 1rem;
          padding: 1rem;
          background: rgba(255, 255, 255, 0.05);
          border-radius: 12px;
          border-left: 3px solid transparent;
          transition: all 0.2s ease;
        }

        .activity-item.severity-low {
          border-left-color: #22c55e;
        }

        .activity-item.severity-medium {
          border-left-color: #fbbf24;
        }

        .activity-item.severity-high {
          border-left-color: #f97316;
        }

        .activity-item.severity-critical {
          border-left-color: #ef4444;
        }

        .activity-time, .activity-timestamp {
          font-size: 0.875rem;
          color: rgba(255, 255, 255, 0.6);
          min-width: 80px;
        }

        .activity-timestamp {
          min-width: 150px;
        }

        .activity-details {
          flex: 1;
        }

        .activity-action {
          font-weight: 500;
          margin-bottom: 0.25rem;
        }

        .activity-type {
          font-size: 0.875rem;
          color: rgba(255, 255, 255, 0.6);
          text-transform: capitalize;
        }

        .activity-badge {
          padding: 0.25rem 0.75rem;
          border-radius: 6px;
          font-size: 0.75rem;
          font-weight: 600;
          text-transform: uppercase;
        }

        .activity-badge.low {
          background: rgba(34, 197, 94, 0.2);
          color: #86efac;
        }

        .activity-badge.medium {
          background: rgba(251, 191, 36, 0.2);
          color: #fcd34d;
        }

        .activity-badge.high {
          background: rgba(249, 115, 22, 0.2);
          color: #fdba74;
        }

        .activity-badge.critical {
          background: rgba(239, 68, 68, 0.2);
          color: #fca5a5;
        }

        .stats-grid {
          display: grid;
          grid-template-columns: repeat(auto-fit, minmax(150px, 1fr));
          gap: 1.5rem;
        }

        .stat-item {
          text-align: center;
          padding: 1.5rem;
          background: rgba(255, 255, 255, 0.05);
          border-radius: 12px;
        }

        .stat-value {
          font-size: 2rem;
          font-weight: 700;
          color: #00d4ff;
          margin-bottom: 0.5rem;
        }

        .stat-label {
          font-size: 0.875rem;
          color: rgba(255, 255, 255, 0.6);
          text-transform: uppercase;
          letter-spacing: 0.05em;
        }

        .config-controls {
          display: grid;
          gap: 1rem;
        }

        .config-item {
          display: flex;
          align-items: center;
          justify-content: space-between;
          padding: 1rem;
          background: rgba(255, 255, 255, 0.05);
          border-radius: 12px;
          transition: all 0.2s ease;
        }

        .config-item:hover {
          background: rgba(255, 255, 255, 0.08);
        }

        .config-info {
          flex: 1;
        }

        .config-name {
          font-weight: 600;
          margin-bottom: 0.25rem;
        }

        .config-desc {
          font-size: 0.875rem;
          color: rgba(255, 255, 255, 0.6);
        }

        .toggle-button {
          width: 56px;
          height: 32px;
          border-radius: 16px;
          border: none;
          background: rgba(255, 255, 255, 0.1);
          cursor: pointer;
          transition: all 0.3s ease;
          display: flex;
          align-items: center;
          justify-content: center;
        }

        .toggle-button:hover {
          background: rgba(255, 255, 255, 0.15);
        }

        .toggle-button.active {
          background: linear-gradient(135deg, #00d4ff, #7b2ff7);
          box-shadow: 0 4px 15px rgba(0, 212, 255, 0.3);
        }

        .override-request {
          padding: 1rem;
        }

        .request-details {
          margin-bottom: 1.5rem;
          padding: 1rem;
          background: rgba(255, 255, 255, 0.05);
          border-radius: 12px;
        }

        .request-info {
          margin-bottom: 0.75rem;
          font-size: 0.95rem;
        }

        .request-info:last-child {
          margin-bottom: 0;
        }

        .request-actions {
          display: flex;
          gap: 1rem;
        }

        .approve-button, .deny-button {
          flex: 1;
          padding: 1rem;
          border: none;
          border-radius: 12px;
          font-weight: 600;
          cursor: pointer;
          transition: all 0.3s ease;
          display: flex;
          align-items: center;
          justify-content: center;
          gap: 0.5rem;
        }

        .approve-button {
          background: linear-gradient(135deg, #22c55e, #10b981);
          color: white;
        }

        .approve-button:hover:not(:disabled) {
          transform: translateY(-2px);
          box-shadow: 0 8px 25px rgba(34, 197, 94, 0.4);
        }

        .approve-button:disabled {
          opacity: 0.5;
          cursor: not-allowed;
        }

        .deny-button {
          background: linear-gradient(135deg, #ef4444, #dc2626);
          color: white;
        }

        .deny-button:hover {
          transform: translateY(-2px);
          box-shadow: 0 8px 25px rgba(239, 68, 68, 0.4);
        }

        .stats-detailed {
          display: grid;
          gap: 1rem;
        }

        .stat-row {
          display: flex;
          justify-content: space-between;
          align-items: center;
          padding: 1rem;
          background: rgba(255, 255, 255, 0.05);
          border-radius: 8px;
        }

        .stat-row strong {
          color: #00d4ff;
          font-weight: 600;
        }

        /* Responsive Design */
        @media (max-width: 768px) {
          .header-content {
            flex-direction: column;
            gap: 1rem;
          }

          .view-switcher {
            width: 100%;
          }

          .view-button {
            flex: 1;
            justify-content: center;
          }

          .content-wrapper {
            padding: 0 1rem;
          }

          .milestone-track {
            padding: 0 1rem;
          }

          .milestone-number {
            width: 50px;
            height: 50px;
            font-size: 1rem;
          }

          .milestone-line {
            margin: 0 0.5rem;
          }

          .stats-grid {
            grid-template-columns: repeat(2, 1fr);
          }

          .request-actions {
            flex-direction: column;
          }
        }

        /* Scrollbar Styling */
        .activity-list.partner::-webkit-scrollbar {
          width: 8px;
        }

        .activity-list.partner::-webkit-scrollbar-track {
          background: rgba(255, 255, 255, 0.05);
          border-radius: 4px;
        }

        .activity-list.partner::-webkit-scrollbar-thumb {
          background: rgba(0, 212, 255, 0.3);
          border-radius: 4px;
        }

        .activity-list.partner::-webkit-scrollbar-thumb:hover {
          background: rgba(0, 212, 255, 0.5);
        }
      `}</style>
    </div>
  );
};

export default SafeGuardMode;