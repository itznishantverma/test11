import { Injectable, UnauthorizedException, ForbiddenException, Logger, BadRequestException } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { ConfigService } from '@nestjs/config';
import { DatabaseService } from '../database/database.service';
import { PermissionsService } from '../permissions/permissions.service';
import { UniqueIdUtil } from '../utils/unique-id.util';
import { JwtUtil } from '../utils/jwt.util';
import { LoginDto, AuthResponseDto } from './dto/login.dto';
import { JwtPayload, UserInfo, User } from '../common/types/user.types';
import { UUID } from 'crypto';
import { SupabaseClient } from '@supabase/supabase-js';
import { SupabaseConfig } from '../config/supabase.config';

@Injectable()
export class AuthService {
  private readonly logger = new Logger(AuthService.name);
  private supabase: SupabaseClient;

  constructor(
    private jwtService: JwtService,
    private configService: ConfigService,
    private databaseService: DatabaseService,
    private permissionsService: PermissionsService,
    private supabaseConfig: SupabaseConfig,
  ) {
    this.supabase = this.supabaseConfig.getClient();
  }

  async login(loginDto: LoginDto): Promise<AuthResponseDto> {
    const { unique_id, password } = loginDto;

    this.logger.log(`Login attempt for unique_id: ${unique_id}`);

    if (!UniqueIdUtil.isValidUniqueIdFormat(unique_id)) {
      throw new BadRequestException('Invalid unique_id format');
    }

    const user = await this.getUserByUniqueId(unique_id);

    if (!user) {
      this.logger.warn(`User not found with unique_id: ${unique_id}`);
      throw new UnauthorizedException('Invalid credentials');
    }

    if (user.status !== 'Active') {
      this.logger.warn(`Inactive user attempting login: ${unique_id} (${user.status})`);
      throw new ForbiddenException('Account is not active');
    }

    const email = UniqueIdUtil.convertToEmail(unique_id);

    try {
      const { data: authData, error: authError } = await this.supabase.auth.signInWithPassword({
        email,
        password,
      });

      if (authError) {
        this.logger.warn(`Authentication failed for ${unique_id}: ${authError.message}`);
        throw new UnauthorizedException('Invalid credentials');
      }

      if (!authData.user) {
        throw new UnauthorizedException('Authentication failed');
      }

      const userPermissions = await this.permissionsService.loadUserPermissions(user.id);

      const payload: Omit<JwtPayload, 'iat' | 'exp'> = {
        sub: user.id,
        unique_id: user.unique_id,
        email: user.email,
        roles: userPermissions.roles,
        permissions: userPermissions.permissions,
        scopes: userPermissions.scopes,
      };

      const secret = this.configService.get<string>('JWT_SECRET');
      const expiration = this.configService.get<string>('JWT_EXPIRATION');

      if (!secret) {
        throw new Error('JWT_SECRET not configured');
      }

      const access_token = JwtUtil.generateToken(payload, secret, expiration);

      this.logger.log(`Successful login for ${unique_id}`);

      return {
        access_token,
        user: {
          id: user.id,
          unique_id: user.unique_id,
          name: `${user.first_name} ${user.last_name}`,
          email: user.email,
          roles: userPermissions.roles,
          status: user.status,
        },
      };
    } catch (error) {
      if (error instanceof UnauthorizedException || error instanceof ForbiddenException) {
        throw error;
      }
      this.logger.error(`Login error for ${unique_id}`, error);
      throw new UnauthorizedException('Authentication failed');
    }
  }

  async validateToken(userId: UUID): Promise<UserInfo | null> {
    const user = await this.getCurrentUser(userId);

    if (!user || user.status !== 'Active') {
      return null;
    }

    return user;
  }

  async getCurrentUser(userId: UUID): Promise<UserInfo> {
    const query = `
      SELECT
        u.id,
        u.unique_id,
        u.first_name,
        u.middle_name,
        u.last_name,
        u.email,
        u.status,
        r.id as role_id,
        r.name as role_name,
        r.role_code
      FROM users u
      JOIN roles r ON r.id = u.role_id
      WHERE u.id = $1
    `;

    const user = await this.databaseService.executeRawQueryOne<
      UserInfo & { first_name: string; middle_name?: string; last_name: string; role_id: UUID; role_name: string; role_code: string }
    >(query, [userId]);

    if (!user) {
      throw new UnauthorizedException('User not found');
    }

    if (user.status !== 'Active') {
      throw new ForbiddenException('Account is not active');
    }

    return {
      id: user.id,
      unique_id: user.unique_id,
      name: `${user.first_name} ${user.last_name}`,
      email: user.email,
      roles: [
        {
          id: user.role_id,
          name: user.role_name,
          role_code: user.role_code,
        },
      ],
      status: user.status,
    };
  }

  async refreshToken(token: string): Promise<{ access_token: string }> {
    const secret = this.configService.get<string>('JWT_SECRET');
    const expiration = this.configService.get<string>('JWT_EXPIRATION');

    if (!secret) {
      throw new Error('JWT_SECRET not configured');
    }

    try {
      const payload = JwtUtil.verifyToken(token, secret);

      const user = await this.getCurrentUser(payload.sub);

      if (!user) {
        throw new UnauthorizedException('User not found');
      }

      const newPayload: Omit<JwtPayload, 'iat' | 'exp'> = {
        sub: payload.sub,
        unique_id: payload.unique_id,
        email: payload.email,
        roles: payload.roles,
        permissions: payload.permissions,
        scopes: payload.scopes,
      };

      const access_token = JwtUtil.generateToken(newPayload, secret, expiration);

      return { access_token };
    } catch (error) {
      throw new UnauthorizedException('Invalid or expired token');
    }
  }

  async logout(token: string): Promise<{ message: string }> {
    this.logger.log('Logout request received');

    try {
      await this.supabase.auth.signOut();
    } catch (error) {
      this.logger.error('Logout error', error);
    }

    return { message: 'Logged out successfully' };
  }

  private async getUserByUniqueId(unique_id: string): Promise<User | null> {
    const query = `
      SELECT
        id,
        auth_user_id,
        unique_id,
        first_name,
        middle_name,
        last_name,
        email,
        phone,
        role_id,
        status,
        created_by,
        created_at,
        updated_at
      FROM users
      WHERE unique_id = $1
    `;

    return await this.databaseService.executeRawQueryOne<User>(query, [unique_id]);
  }
}
