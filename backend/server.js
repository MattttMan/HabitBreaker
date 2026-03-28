/**
 * HabitBreaker Backend
 *
 * Handles Stripe payment processing for the iOS app.
 * Deploy to Render, Railway, Heroku, or any Node.js host.
 *
 * Setup:
 *   npm install
 *   Set environment variables (see .env.example)
 *   node server.js
 */

const express = require('express');
const stripe = require('stripe')(process.env.STRIPE_SECRET_KEY);
const cors = require('cors');

const app = express();
app.use(express.json());
app.use(cors({ origin: true }));

// ─── Health ───────────────────────────────────────────────────────────────────

app.get('/health', (req, res) => res.json({ status: 'ok' }));

// ─── Create or fetch Stripe customer ──────────────────────────────────────────

app.post('/create-customer', async (req, res) => {
  const { email, userID } = req.body;
  if (!email || !userID) return res.status(400).json({ error: 'Missing email or userID' });

  try {
    // Check if customer already exists
    const existing = await stripe.customers.search({
      query: `metadata['userID']:'${userID}'`,
    });

    if (existing.data.length > 0) {
      return res.json({ customerID: existing.data[0].id });
    }

    const customer = await stripe.customers.create({
      email,
      metadata: { userID },
    });

    res.json({ customerID: customer.id });
  } catch (err) {
    console.error('create-customer error:', err);
    res.status(500).json({ error: err.message });
  }
});

// ─── Create SetupIntent (for saving a card without charging) ──────────────────

app.post('/setup-intent', async (req, res) => {
  const { customerID } = req.body;
  if (!customerID) return res.status(400).json({ error: 'Missing customerID' });

  try {
    const setupIntent = await stripe.setupIntents.create({
      customer: customerID,
      payment_method_types: ['card'],
      usage: 'off_session',
    });

    res.json({ clientSecret: setupIntent.client_secret });
  } catch (err) {
    console.error('setup-intent error:', err);
    res.status(500).json({ error: err.message });
  }
});

// ─── Charge for habit breach & transfer to organization ───────────────────────

app.post('/charge-breach', async (req, res) => {
  const { amount, currency = 'usd', customerID, destination, description } = req.body;

  if (!amount || !customerID || !destination) {
    return res.status(400).json({ error: 'Missing required fields' });
  }

  if (amount < 50) { // Stripe minimum $0.50
    return res.status(400).json({ error: 'Amount too small (minimum $0.50)' });
  }

  try {
    // Get the customer's default payment method
    const customer = await stripe.customers.retrieve(customerID);
    const paymentMethodID = customer.invoice_settings?.default_payment_method;

    if (!paymentMethodID) {
      return res.status(400).json({ error: 'No payment method on file' });
    }

    // Create and confirm payment intent with transfer to the organization
    // Platform fee: 3% (to cover processing costs)
    const platformFee = Math.round(amount * 0.03);

    const paymentIntent = await stripe.paymentIntents.create({
      amount, // in cents
      currency,
      customer: customerID,
      payment_method: paymentMethodID,
      confirm: true,
      off_session: true,
      description,
      transfer_data: {
        destination, // Organization's Stripe Connect account
      },
      application_fee_amount: platformFee,
      metadata: {
        type: 'habit_breach',
        customerID,
      },
    });

    res.json({ paymentIntentID: paymentIntent.id, status: paymentIntent.status });
  } catch (err) {
    console.error('charge-breach error:', err);

    // Handle specific Stripe errors
    if (err.code === 'authentication_required') {
      return res.status(402).json({ error: 'Card requires authentication', code: err.code });
    }
    if (err.code === 'card_declined') {
      return res.status(402).json({ error: 'Card declined', code: err.code });
    }

    res.status(500).json({ error: err.message });
  }
});

// ─── Webhook (Stripe events) ──────────────────────────────────────────────────

app.post('/webhook', express.raw({ type: 'application/json' }), async (req, res) => {
  const sig = req.headers['stripe-signature'];
  let event;

  try {
    event = stripe.webhooks.constructEvent(req.body, sig, process.env.STRIPE_WEBHOOK_SECRET);
  } catch (err) {
    return res.status(400).send(`Webhook Error: ${err.message}`);
  }

  switch (event.type) {
    case 'payment_intent.succeeded':
      console.log('Payment succeeded:', event.data.object.id);
      break;
    case 'payment_intent.payment_failed':
      console.log('Payment failed:', event.data.object.id);
      // TODO: Notify user, flag breach as failed in Firestore
      break;
    default:
      console.log('Unhandled event type:', event.type);
  }

  res.json({ received: true });
});

// ─── Start ────────────────────────────────────────────────────────────────────

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => {
  console.log(`HabitBreaker backend running on port ${PORT}`);
});
