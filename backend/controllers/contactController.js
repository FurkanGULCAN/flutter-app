const sendMail = require('../utils/sendMail');
const path = require('path');
const fs = require('fs');

exports.sendContactMail = async (req, res) => {
  try {
    const { name, email, phone, subject, message, address } = req.body;
    let attachments = [];
    if (req.file) {
      attachments.push({
        filename: req.file.originalname,
        path: req.file.path
      });
    }

    const html = `
      <h2>Yeni İletişim Formu Mesajı</h2>
      <p><b>Ad Soyad:</b> ${name}</p>
      <p><b>E-posta:</b> ${email}</p>
      <p><b>Telefon:</b> ${phone}</p>
      <p><b>Konu:</b> ${subject}</p>
      <p><b>Adres:</b> ${address || '-'}</p>
      <p><b>Mesaj:</b><br/>${message}</p>
    `;

    // 1. Admin'e mail gönder
    await sendMail({
      to: 'info@fmdevtech.com.tr',
      subject: `İletişim Formu: ${subject}`,
      html,
      attachments,
      replyTo: email
    });

    // 2. Kullanıcıya onay maili gönder
    // HTML şablonunu oku ve ad ile doldur
    const templatePath = path.join(__dirname, '../templates/contact_ack.html');
    let ackHtml = fs.readFileSync(templatePath, 'utf8');
    ackHtml = ackHtml.replace('{{name}}', name);

    await sendMail({
      to: email,
      subject: 'Formunuz Bize Ulaştı! | İSPDER',
      html: ackHtml
    });

    // Dosya yüklendiyse, mail gönderildikten sonra sil
    if (req.file) {
      fs.unlink(req.file.path, () => {});
    }

    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Mail gönderilemedi', error: err.message });
  }
};
