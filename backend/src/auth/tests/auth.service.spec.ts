import { Test, TestingModule } from '@nestjs/testing';
import { UnauthorizedException, ForbiddenException } from '@nestjs/common';
import { AuthService } from '../auth.service';
import { JwtService } from '@nestjs/jwt';
import { ConfigService } from '@nestjs/config';
import { DatabaseService } from '../../database/database.service';
import { PermissionsService } from '../../permissions/permissions.service';
import { SupabaseConfig } from '../../config/supabase.config';
import { createClient } from '@supabase/supabase-js';
import { LoginDto } from '../dto/login.dto';
import { UUID } from 'crypto';

jest.mock('@supabase/supabase-js');

describe('AuthService', () => {
  let service: AuthService;
  let jwtService: JwtService;
  let databaseService: DatabaseService;
  let permissionsService: PermissionsService;
  let mockSupabaseClient: any;

  const mockUser = {
    id: '123e4567-e89b-12d3-a456-426614174000' as UUID,
    auth_user_id: '123e4567-e89b-12d3-a456-426614174001' as UUID,
    unique_id: 'TIME26AD0001',
    first_name: 'John',
    last_name: 'Doe',
    email: 'john.doe@example.com',
    role_id: '123e4567-e89b-12d3-a456-426614174002' as UUID,
    status: 'Active',
    created_at: new Date(),
    updated_at: new Date(),
  };

  beforeEach(async () => {
    mockSupabaseClient = {
      auth: {
        signInWithPassword: jest.fn(),
        signOut: jest.fn(),
      },
    };

    (createClient as jest.Mock).mockReturnValue(mockSupabaseClient);

    const module: TestingModule = await Test.createTestingModule({
      providers: [
        AuthService,
        {
          provide: JwtService,
          useValue: {
            sign: jest.fn(),
            verify: jest.fn(),
          },
        },
        {
          provide: ConfigService,
          useValue: {
            get: jest.fn((key: string) => {
              if (key === 'JWT_SECRET') return 'test-secret-key-with-32-characters';
              if (key === 'JWT_EXPIRATION') return '24h';
              return null;
            }),
          },
        },
        {
          provide: DatabaseService,
          useValue: {
            executeRawQueryOne: jest.fn(),
            executeRawQuery: jest.fn(),
          },
        },
        {
          provide: PermissionsService,
          useValue: {
            loadUserPermissions: jest.fn(),
          },
        },
        {
          provide: SupabaseConfig,
          useValue: {
            getClient: jest.fn(() => mockSupabaseClient),
          },
        },
      ],
    }).compile();

    service = module.get<AuthService>(AuthService);
    jwtService = module.get<JwtService>(JwtService);
    databaseService = module.get<DatabaseService>(DatabaseService);
    permissionsService = module.get<PermissionsService>(PermissionsService);
  });

  afterEach(() => {
    jest.clearAllMocks();
  });

  describe('login', () => {
    const loginDto: LoginDto = {
      unique_id: 'TIME26AD0001',
      password: 'password123',
    };

    it('should successfully login with valid credentials', async () => {
      (databaseService.executeRawQueryOne as jest.Mock).mockResolvedValue(mockUser);
      mockSupabaseClient.auth.signInWithPassword.mockResolvedValue({
        data: { user: { id: mockUser.auth_user_id } },
        error: null,
      });
      (permissionsService.loadUserPermissions as jest.Mock).mockResolvedValue({
        roles: [{ id: mockUser.role_id, name: 'Admin', role_code: 'AD' }],
        permissions: { 'STU.V.first_name': true },
        scopes: [],
      });
      (jwtService.sign as jest.Mock).mockReturnValue('jwt-token');

      const result = await service.login(loginDto);

      expect(result).toHaveProperty('access_token');
      expect(result).toHaveProperty('user');
      expect(result.user.unique_id).toBe(mockUser.unique_id);
    });

    it('should throw UnauthorizedException for invalid unique_id format', async () => {
      const invalidLoginDto: LoginDto = {
        unique_id: 'INVALID',
        password: 'password123',
      };

      await expect(service.login(invalidLoginDto)).rejects.toThrow(UnauthorizedException);
    });

    it('should throw UnauthorizedException for non-existent user', async () => {
      (databaseService.executeRawQueryOne as jest.Mock).mockResolvedValue(null);

      await expect(service.login(loginDto)).rejects.toThrow(UnauthorizedException);
    });

    it('should throw ForbiddenException for inactive user', async () => {
      const inactiveUser = { ...mockUser, status: 'Inactive' };
      (databaseService.executeRawQueryOne as jest.Mock).mockResolvedValue(inactiveUser);

      await expect(service.login(loginDto)).rejects.toThrow(ForbiddenException);
    });

    it('should throw UnauthorizedException for wrong password', async () => {
      (databaseService.executeRawQueryOne as jest.Mock).mockResolvedValue(mockUser);
      mockSupabaseClient.auth.signInWithPassword.mockResolvedValue({
        data: null,
        error: { message: 'Invalid login credentials' },
      });

      await expect(service.login(loginDto)).rejects.toThrow(UnauthorizedException);
    });
  });

  describe('validateToken', () => {
    it('should return user info for valid token', async () => {
      (databaseService.executeRawQueryOne as jest.Mock).mockResolvedValue({
        ...mockUser,
        role_id: mockUser.role_id,
        role_name: 'Admin',
        role_code: 'AD',
      });

      const result = await service.validateToken(mockUser.id);

      expect(result).toHaveProperty('id', mockUser.id);
      expect(result).toHaveProperty('unique_id', mockUser.unique_id);
    });

    it('should return null for inactive user', async () => {
      (databaseService.executeRawQueryOne as jest.Mock).mockResolvedValue({
        ...mockUser,
        status: 'Inactive',
        role_id: mockUser.role_id,
        role_name: 'Admin',
        role_code: 'AD',
      });

      const result = await service.validateToken(mockUser.id);

      expect(result).toBeNull();
    });

    it('should return null for non-existent user', async () => {
      (databaseService.executeRawQueryOne as jest.Mock).mockResolvedValue(null);

      const result = await service.validateToken(mockUser.id);

      expect(result).toBeNull();
    });
  });

  describe('getCurrentUser', () => {
    it('should return current user info', async () => {
      (databaseService.executeRawQueryOne as jest.Mock).mockResolvedValue({
        ...mockUser,
        role_id: mockUser.role_id,
        role_name: 'Admin',
        role_code: 'AD',
      });

      const result = await service.getCurrentUser(mockUser.id);

      expect(result).toHaveProperty('id', mockUser.id);
      expect(result).toHaveProperty('name');
      expect(result).toHaveProperty('roles');
    });

    it('should throw UnauthorizedException for non-existent user', async () => {
      (databaseService.executeRawQueryOne as jest.Mock).mockResolvedValue(null);

      await expect(service.getCurrentUser(mockUser.id)).rejects.toThrow(UnauthorizedException);
    });

    it('should throw ForbiddenException for inactive user', async () => {
      (databaseService.executeRawQueryOne as jest.Mock).mockResolvedValue({
        ...mockUser,
        status: 'Inactive',
        role_id: mockUser.role_id,
        role_name: 'Admin',
        role_code: 'AD',
      });

      await expect(service.getCurrentUser(mockUser.id)).rejects.toThrow(ForbiddenException);
    });
  });

  describe('refreshToken', () => {
    it('should refresh token successfully', async () => {
      (databaseService.executeRawQueryOne as jest.Mock).mockResolvedValue({
        ...mockUser,
        role_id: mockUser.role_id,
        role_name: 'Admin',
        role_code: 'AD',
      });
      (jwtService.verify as jest.Mock).mockReturnValue({
        sub: mockUser.id,
        unique_id: mockUser.unique_id,
        email: mockUser.email,
        roles: [],
        permissions: {},
        scopes: [],
      });
      (jwtService.sign as jest.Mock).mockReturnValue('new-jwt-token');

      const result = await service.refreshToken('old-token');

      expect(result).toHaveProperty('access_token', 'new-jwt-token');
    });

    it('should throw UnauthorizedException for invalid token', async () => {
      (jwtService.verify as jest.Mock).mockImplementation(() => {
        throw new Error('Invalid token');
      });

      await expect(service.refreshToken('invalid-token')).rejects.toThrow(UnauthorizedException);
    });
  });

  describe('logout', () => {
    it('should logout successfully', async () => {
      mockSupabaseClient.auth.signOut.mockResolvedValue({ error: null });

      const result = await service.logout('');

      expect(result).toHaveProperty('message', 'Logged out successfully');
    });
  });
});
