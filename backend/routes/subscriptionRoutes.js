const express = require('express');
const { body, validationResult } = require('express-validator');
const { protect, adminOnly } = require('../middleware/auth');
const Subscription = require('../models/Subscription');
const User = require('../models/User');
const Settings = require('../models/Settings');
const Razorpay = require('razorpay');

const router = express.Router();

// Initialize Razorpay
const razorpay = new Razorpay({
  key_id: process.env.RAZORPAY_KEY_ID || 'rzp_test_placeholder',
  key_secret: process.env.RAZORPAY_KEY_SECRET || 'secret_placeholder'
});

// GET /api/subscriptions or /api/admin/subscriptions - Get all subscriptions (Publicly accessible)
router.get(['/', ''], async (req, res) => {
  try {
    const subscriptions = await Subscription.find({ isActive: true }).sort({ createdAt: -1 });
    res.status(200).json({ success: true, data: { subscriptions } });
  } catch (error) {
    res.status(500).json({ success: false, message: 'Error fetching subscriptions' });
  }
});

// GET /api/subscriptions/:id - Get single subscription (Publicly accessible)
router.get(['/:id', '/:id/'], async (req, res) => {
  try {
    const subscription = await Subscription.findById(req.params.id);
    if (!subscription) return res.status(404).json({ success: false, message: 'Subscription not found' });
    res.status(200).json({ success: true, data: { subscription } });
  } catch (error) {
    res.status(500).json({ success: false, message: 'Error fetching subscription' });
  }
});

// POST /api/admin/subscriptions - Create subscription (Admin only)
router.post(['/', ''], protect, adminOnly, [
  body('name').trim().notEmpty().withMessage('Name is required'),
  body('price').isNumeric().withMessage('Price must be a number'),
  body('duration').isNumeric().withMessage('Duration must be a number'),
], async (req, res) => {
  try {
    const errors = validationResult(req);
    if (!errors.isEmpty()) return res.status(400).json({ success: false, errors: errors.array() });

    const subscription = await Subscription.create(req.body);
    res.status(201).json({ success: true, message: 'Subscription created', data: { subscription } });
  } catch (error) {
    res.status(500).json({ success: false, message: 'Error creating subscription' });
  }
});

// PUT /api/admin/subscriptions/:id - Update subscription (Admin only)
router.put(['/:id', '/:id/'], protect, adminOnly, async (req, res) => {
  try {
    const subscription = await Subscription.findByIdAndUpdate(
      req.params.id,
      req.body,
      { new: true, runValidators: true }
    );
    if (!subscription) return res.status(404).json({ success: false, message: 'Subscription not found' });
    res.status(200).json({ success: true, message: 'Subscription updated', data: { subscription } });
  } catch (error) {
    res.status(500).json({ success: false, message: 'Error updating subscription' });
  }
});

// DELETE /api/admin/subscriptions/:id - Delete subscription (Admin only)
router.delete(['/:id', '/:id/'], protect, adminOnly, async (req, res) => {
  try {
    const subscription = await Subscription.findByIdAndDelete(req.params.id);
    if (!subscription) return res.status(404).json({ success: false, message: 'Subscription not found' });
    res.status(200).json({ success: true, message: 'Subscription deleted' });
  } catch (error) {
    res.status(500).json({ success: false, message: 'Error deleting subscription' });
  }
});

// POST /api/subscription/create-order - Create Razorpay order for subscription (Protected)
router.post('/create-order', protect, async (req, res) => {
  try {
    const { subscriptionId } = req.body;
    
    // Get subscription plan
    const subscription = await Subscription.findById(subscriptionId);
    if (!subscription) {
      return res.status(404).json({ success: false, message: 'Subscription plan not found' });
    }

    // Create Razorpay order
    const options = {
      amount: subscription.price * 100, // Amount in paise
      currency: 'INR',
      receipt: `subscription_${Date.now()}`,
      notes: {
        subscriptionId: subscriptionId,
        userId: req.user._id
      }
    };

    const order = await razorpay.orders.create(options);
    
    res.status(200).json({
      success: true,
      data: {
        orderId: order.id,
        amount: order.amount,
        currency: order.currency,
        keyId: process.env.RAZORPAY_KEY_ID
      }
    });
  } catch (error) {
    console.error('Create order error:', error);
    res.status(500).json({ success: false, message: 'Error creating order' });
  }
});

// POST /api/subscription/verify - Verify subscription payment (Protected)
router.post('/verify', protect, async (req, res) => {
  try {
    const { razorpayOrderId, razorpayPaymentId, razorpaySignature, subscriptionId } = req.body;

    // Verify signature
    const crypto = require('crypto');
    const generatedSignature = crypto
      .createHmac('sha256', process.env.RAZORPAY_KEY_SECRET)
      .update(`${razorpayOrderId}|${razorpayPaymentId}`)
      .digest('hex');

    if (generatedSignature !== razorpaySignature) {
      return res.status(400).json({ success: false, message: 'Invalid payment signature' });
    }

    // Update user subscription status
    const user = await User.findById(req.user._id);
    if (!user) {
      return res.status(404).json({ success: false, message: 'User not found' });
    }

    const subscription = await Subscription.findById(subscriptionId);
    if (!subscription) {
      return res.status(404).json({ success: false, message: 'Subscription plan not found' });
    }

    // Set subscription expiry based on plan duration
    const expiryDate = new Date();
    if (subscription.durationType === 'months') {
      expiryDate.setMonth(expiryDate.getMonth() + subscription.duration);
    } else if (subscription.durationType === 'years') {
      expiryDate.setFullYear(expiryDate.getFullYear() + subscription.duration);
    } else {
      expiryDate.setDate(expiryDate.getDate() + subscription.duration);
    }

    user.isSubscribed = true;
    user.subscriptionExpiry = expiryDate;
    user.subscriptionPlan = subscriptionId;
    await user.save();

    res.status(200).json({
      success: true,
      message: 'Subscription verified successfully',
      data: {
        expiryDate: user.subscriptionExpiry,
        planName: subscription.name
      }
    });
  } catch (error) {
    console.error('Verify subscription error:', error);
    res.status(500).json({ success: false, message: 'Error verifying subscription' });
  }
});

// POST /api/subscription/trial/consume - Consume trial feature (Protected)
router.post('/trial/consume', protect, async (req, res) => {
  try {
    const { feature } = req.body;
    
    const user = await User.findById(req.user._id);
    if (!user) {
      return res.status(404).json({ success: false, message: 'User not found' });
    }

    // Initialize trial usage if not exists
    if (!user.trialUsage) {
      user.trialUsage = {};
    }

    const MAX_TRIALS = 2;
    const currentUsage = user.trialUsage[feature] || 0;

    if (currentUsage >= MAX_TRIALS) {
      return res.status(400).json({ 
        success: false, 
        message: 'Trial limit exceeded for this feature',
        remaining: 0
      });
    }

    // Increment trial usage atomically
    user.trialUsage[feature] = currentUsage + 1;
    await user.save();

    res.status(200).json({
      success: true,
      message: 'Trial consumed successfully',
      data: {
        feature,
        usage: user.trialUsage[feature],
        remaining: MAX_TRIALS - user.trialUsage[feature]
      }
    });
  } catch (error) {
    console.error('Consume trial error:', error);
    res.status(500).json({ success: false, message: 'Error consuming trial' });
  }
});

// GET /api/subscription/status - Get subscription status and trial usage (Protected)
router.get('/status', protect, async (req, res) => {
  try {
    const user = await User.findById(req.user._id).select('-password -otp');
    if (!user) {
      return res.status(404).json({ success: false, message: 'User not found' });
    }

    const isSubscriptionActive = user.isSubscribed && 
      user.subscriptionExpiry && 
      new Date(user.subscriptionExpiry) > new Date();

    res.status(200).json({
      success: true,
      data: {
        isSubscribed: isSubscriptionActive,
        subscriptionExpiry: user.subscriptionExpiry,
        subscriptionPlan: user.subscriptionPlan,
        trialUsage: user.trialUsage || {}
      }
    });
  } catch (error) {
    console.error('Get subscription status error:', error);
    res.status(500).json({ success: false, message: 'Error fetching subscription status' });
  }
});

// GET /api/settings/subscription-amount - Fetch subscription amount
router.get('/subscription-amount', async (req, res) => {
  try {
    let setting = await Settings.findOne({ key: 'subscription_amount' });
    const amount = setting ? setting.value : 149;
    res.status(200).json({ subscriptionAmount: amount });
  } catch (error) {
    res.status(500).json({ success: false, message: 'Error fetching subscription amount' });
  }
});

// PUT /api/settings/subscription-amount - Update subscription amount
router.put('/subscription-amount', protect, adminOnly, async (req, res) => {
  try {
    const { amount } = req.body;
    let setting = await Settings.findOneAndUpdate(
      { key: 'subscription_amount' },
      { value: amount },
      { upsert: true, new: true }
    );
    res.status(200).json({
      message: 'Subscription amount updated successfully',
      subscriptionAmount: setting.value
    });
  } catch (error) {
    res.status(500).json({ success: false, message: 'Error updating subscription amount' });
  }
});

module.exports = router;
