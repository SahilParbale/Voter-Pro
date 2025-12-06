import { serve } from "https://deno.land/std@0.168.0/http/server.ts"

const corsHeaders = {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

serve(async (req) => {
    if (req.method === 'OPTIONS') {
        return new Response('ok', { headers: corsHeaders })
    }

    try {
        const { to, message } = await req.json()

        if (!to || !message) {
            throw new Error('Missing to or message')
        }

        const accountSid = Deno.env.get('TWILIO_ACCOUNT_SID')
        const authToken = Deno.env.get('TWILIO_AUTH_TOKEN')
        const fromNumber = Deno.env.get('TWILIO_PHONE_NUMBER')

        if (!accountSid || !authToken || !fromNumber) {
            console.error('Missing Twilio credentials')
            // For demo/development purposes, if creds are missing, we'll just log it and return success
            // This prevents the UI from breaking if the user hasn't set up Twilio yet.
            console.log(`[MOCK SMS] To: ${to}, Message: ${message}`)
            return new Response(
                JSON.stringify({ success: true, message: 'Mock SMS sent (credentials missing)' }),
                { headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
            )
        }

        const response = await fetch(
            `https://api.twilio.com/2010-04-01/Accounts/${accountSid}/Messages.json`,
            {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/x-www-form-urlencoded',
                    'Authorization': `Basic ${btoa(`${accountSid}:${authToken}`)}`,
                },
                body: new URLSearchParams({
                    To: to,
                    From: fromNumber,
                    Body: message,
                }),
            }
        )

        const data = await response.json()

        if (!response.ok) {
            console.error('Twilio Error:', data)
            throw new Error(data.message || 'Failed to send SMS')
        }

        return new Response(
            JSON.stringify({ success: true, data }),
            { headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
        )

    } catch (error) {
        return new Response(
            JSON.stringify({ error: error.message }),
            { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
        )
    }
})
