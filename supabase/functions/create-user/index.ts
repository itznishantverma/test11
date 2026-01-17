// Supabase Edge Function: Create User with unique_id
// Deploy: supabase functions deploy create-user

import { serve } from 'https://deno.land/std@0.168.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const INSTITUTE_CODE = Deno.env.get('INSTITUTE_CODE') || 'TIME';

interface CreateUserRequest {
  roleCode: string;
  firstName: string;
  middleName?: string;
  lastName: string;
  email?: string;
  phone?: string;
  password?: string;
}

interface CreateUserResponse {
  success: boolean;
  data?: {
    uniqueId: string;
    userId: string;
    tempPassword?: string;
  };
  error?: string;
}

serve(async (req) => {
  // CORS headers
  const corsHeaders = {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  };

  // Handle OPTIONS request for CORS
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    // Initialize Supabase client with service role
    const supabaseAdmin = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
      {
        auth: {
          autoRefreshToken: false,
          persistSession: false,
        },
      }
    );

    // Parse request body
    const requestData: CreateUserRequest = await req.json();
    const { roleCode, firstName, middleName, lastName, email, phone, password } = requestData;

    // Validate required fields
    if (!roleCode || !firstName || !lastName) {
      return new Response(
        JSON.stringify({
          success: false,
          error: 'Missing required fields: roleCode, firstName, lastName',
        } as CreateUserResponse),
        {
          status: 400,
          headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        }
      );
    }

    // Generate unique_id
    const uniqueId = await generateUniqueId(supabaseAdmin, roleCode);

    // Generate temporary password if not provided
    const tempPassword = password || generateTempPassword();

    // Create email from unique_id
    const authEmail = email || `${uniqueId.toLowerCase()}@${Deno.env.get('AUTH_EMAIL_DOMAIN') || 'yourdomain.com'}`;

    // Get role ID from role_code
    const { data: role, error: roleError } = await supabaseAdmin
      .from('roles')
      .select('id')
      .eq('role_code', roleCode)
      .single();

    if (roleError || !role) {
      return new Response(
        JSON.stringify({
          success: false,
          error: `Invalid role code: ${roleCode}`,
        } as CreateUserResponse),
        {
          status: 400,
          headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        }
      );
    }

    // Create user in Supabase Auth
    const { data: authUser, error: authError } = await supabaseAdmin.auth.admin.createUser({
      email: authEmail,
      password: tempPassword,
      email_confirm: true,
      user_metadata: {
        unique_id: uniqueId,
        role_code: roleCode,
      },
    });

    if (authError || !authUser.user) {
      return new Response(
        JSON.stringify({
          success: false,
          error: `Failed to create auth user: ${authError?.message}`,
        } as CreateUserResponse),
        {
          status: 500,
          headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        }
      );
    }

    // Create user in users table
    const { data: user, error: userError } = await supabaseAdmin
      .from('users')
      .insert({
        auth_user_id: authUser.user.id,
        unique_id: uniqueId,
        first_name: firstName,
        middle_name: middleName || null,
        last_name: lastName,
        email: authEmail,
        phone: phone || null,
        role_id: role.id,
        status: 'Active',
      })
      .select()
      .single();

    if (userError) {
      // Rollback: Delete auth user if users table insert fails
      await supabaseAdmin.auth.admin.deleteUser(authUser.user.id);

      return new Response(
        JSON.stringify({
          success: false,
          error: `Failed to create user profile: ${userError.message}`,
        } as CreateUserResponse),
        {
          status: 500,
          headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        }
      );
    }

    // Audit log
    await supabaseAdmin.from('audit_logs').insert({
      user_id: user.id,
      module: 'Users',
      action: 'Create',
      entity_id: user.id,
      entity_type: 'users',
      new_values: {
        unique_id: uniqueId,
        first_name: firstName,
        last_name: lastName,
        role_code: roleCode,
      },
    });

    // Return success response
    return new Response(
      JSON.stringify({
        success: true,
        data: {
          uniqueId,
          userId: user.id,
          tempPassword: password ? undefined : tempPassword, // Only return if auto-generated
        },
      } as CreateUserResponse),
      {
        status: 200,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      }
    );
  } catch (error) {
    console.error('Error in create-user function:', error);

    return new Response(
      JSON.stringify({
        success: false,
        error: error.message || 'Internal server error',
      } as CreateUserResponse),
      {
        status: 500,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      }
    );
  }
});

/**
 * Generate unique_id with collision detection
 */
async function generateUniqueId(
  supabase: any,
  roleCode: string,
  maxAttempts = 10
): Promise<string> {
  const year = new Date().getFullYear().toString().slice(-2);

  for (let attempt = 0; attempt < maxAttempts; attempt++) {
    // Generate random 4-digit serial
    const serial = Math.floor(1000 + Math.random() * 9000).toString();
    const uniqueId = `${INSTITUTE_CODE}${year}${roleCode.toUpperCase()}${serial}`;

    // Check if unique_id already exists
    const { data: existing } = await supabase
      .from('users')
      .select('id')
      .eq('unique_id', uniqueId)
      .single();

    if (!existing) {
      return uniqueId;
    }
  }

  throw new Error(`Failed to generate unique_id after ${maxAttempts} attempts`);
}

/**
 * Generate temporary password
 */
function generateTempPassword(): string {
  const length = 12;
  const charset = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!@#$%^&*';
  let password = '';

  for (let i = 0; i < length; i++) {
    const randomIndex = Math.floor(Math.random() * charset.length);
    password += charset[randomIndex];
  }

  return password;
}
