const nodemailer = require('nodemailer');

module.exports = async ({ to, subject, text, html, attachments, replyTo }) => {
  const transporter = nodemailer.createTransport({
    host: process.env.SMTP_HOST,
    port: process.env.SMTP_PORT,
    auth: {
      user: process.env.SMTP_USER,
      pass: process.env.SMTP_PASS
    }
  });

  await transporter.sendMail({
    from: `"İSPDER" <${process.env.SMTP_USER}>`,
    to,
    subject,
    text,
    html,
    attachments,
    replyTo
  });
};

