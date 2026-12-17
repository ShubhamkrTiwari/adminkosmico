const express = require('express');
const { protect, adminOnly } = require('../middleware/auth');
const Lead = require('../models/Lead');

const router = express.Router();

router.use(protect);
router.use(adminOnly);

// GET /api/admin/leads - Get all leads
router.get(['/', ''], async (req, res) => {
  try {
    const leads = await Lead.find().sort({ createdAt: -1 });
    res.status(200).json({ success: true, leads });
  } catch (error) {
    console.error('Fetch leads error:', error);
    res.status(500).json({ success: false, message: 'Error fetching leads' });
  }
});

// GET /api/admin/leads/:id - Get lead details by ID
router.get(['/:id', '/:id/'], async (req, res) => {
  try {
    const lead = await Lead.findById(req.params.id);
    if (!lead) {
      return res.status(404).json({ success: false, message: 'Lead not found' });
    }
    res.status(200).json({ success: true, lead });
  } catch (error) {
    console.error('Get lead error:', error);
    res.status(500).json({ success: false, message: 'Error fetching lead' });
  }
});

// DELETE /api/admin/leads/:id - Delete lead by ID
router.delete(['/:id', '/:id/'], async (req, res) => {
  try {
    const lead = await Lead.findByIdAndDelete(req.params.id);
    if (!lead) {
      return res.status(404).json({ success: false, message: 'Lead not found' });
    }
    res.status(200).json({ success: true, message: 'Lead deleted successfully' });
  } catch (error) {
    console.error('Delete lead error:', error);
    res.status(500).json({ success: false, message: 'Error deleting lead' });
  }
});

module.exports = router;
