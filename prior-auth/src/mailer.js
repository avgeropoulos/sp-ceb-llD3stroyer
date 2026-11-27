// Outgoing email: invitations, password resets, email confirmation.
// Messages carry only names, links and counts. Never request content or patient details.
//
//   SMTP_URL   smtp(s)://user:pass@host:port  (any provider; use one that will sign a BAA if you ever
//              extend email beyond account messages)
//   MAIL_FROM  "Prior Auth Desk <no-reply@example.com>"
// Without SMTP_URL, email is off: the app falls back to showing temporary passwords on screen,
// and "Forgot password" tells people to ask their clinic admin.

import nodemailer from 'nodemailer';

export function createMailer(env = process.env) {
  // SMTP_URL=console prints messages to the server log instead of sending them (development only:
  // the messages contain sign-in links, so this is refused in production).
  const consoleMode = env.SMTP_URL === 'console';
  if (consoleMode && env.NODE_ENV === 'production') {
    console.warn('  SMTP_URL=console is ignored in production; email is off.');
  }
  const enabled = Boolean(env.SMTP_URL) && !(consoleMode && env.NODE_ENV === 'production');
  const from = env.MAIL_FROM || 'Prior Auth Desk <no-reply@localhost>';
  const transport = !enabled ? null : consoleMode ? nodemailer.createTransport({ jsonTransport: true }) : nodemailer.createTransport(env.SMTP_URL);

  return {
    enabled,
    async send({ to, subject, text }) {
      if (!transport) return false;
      try {
        const info = await transport.sendMail({ from, to, subject, text });
        if (consoleMode) console.log(`[mail:console] to=${to} subject="${subject}"\n${text}\n`);
        return Boolean(info);
      } catch (err) {
        // Never log the message body: it contains a sign-in link.
        console.error(`[mail] send failed: ${err?.code || err?.constructor?.name}`);
        return false;
      }
    },
  };
}

const SIGN_OFF = '\n\nIf you did not expect this email, you can ignore it.\n\nPrior Auth Desk';

export const templates = {
  // Names typed by customers are quoted, so they read as names and not as our own words.
  invite: ({ clinicName, inviter, link }) => ({
    subject: `Invitation to join “${clinicName}” on Prior Auth Desk`,
    text:
      `“${inviter}” has invited you to join the clinic “${clinicName}” on Prior Auth Desk, where clinic staff prepare prior authorization requests.\n\n` +
      `Set your password and sign in here (this link works for 7 days):\n${link}${SIGN_OFF}`,
  }),
  reset: ({ link }) => ({
    subject: 'Reset your Prior Auth Desk password',
    text: `Someone asked to reset the password for this account.\n\nChoose a new password here (this link works for 1 hour):\n${link}${SIGN_OFF}`,
  }),
  confirmSignup: ({ clinicName, link }) => ({
    subject: 'Confirm your email to start your Prior Auth Desk trial',
    text: `Thanks for signing up “${clinicName}” for a free trial of Prior Auth Desk.\n\nConfirm your email address to create your account (this link works for 24 hours):\n${link}${SIGN_OFF}`,
  }),
  verify: ({ clinicName, link }) => ({
    subject: 'Confirm your email for Prior Auth Desk',
    text: `Please confirm this is your email address for “${clinicName}” on Prior Auth Desk:\n${link}${SIGN_OFF}`,
  }),
};
