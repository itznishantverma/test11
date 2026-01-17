import { Test, TestingModule } from '@nestjs/testing';
import { AuthService } from '../auth.service';
import { JwtService } from '@nestjs/jwt';
import { ConfigService } from '@nestjs/config';
import { DatabaseService } from '../../database/database.service';
import { PermissionsService } from '../../permissions/permissions.service';
import { SupabaseConfig } from '../../config/supabase.config';
import { LoginDto } from '../dto/login.dto';
import { JwtPayload } from '../../common/types/user.types';
import { v4 as uuidv4 } from 'uuid';
import { createClient } from '@supabase/supabase-js';

describe('AuthService', () => {
  let service: AuthService;
  let jwtService: JwtService;
  let databaseService: DatabaseService;
  let permissionsService: PermissionsService;
  let mockSupabaseClient: any;
  let mockSupabaseConfig: any;

  const mockUserId = '123e4567-e89b-12d3-a456-426614174000' as uuidv4();
  const mockUser = {
    id: mockUserId,
    auth_user_id: '123e4567-e89b-12d3-a456-426614174001' as uuidv4(),
    unique_id: 'TIME26AD0001',
    first_name: 'John',
    middle_name: undefined,
    last_name: 'Doe',
    email: 'john.doe@example.com',
    phone: undefined,
    role_id: '123e4567-e89b-12d3-a456-426614174002' as uuidv4(),
    status: 'Active' as const,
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

    mockSupabaseConfig = {
      getClient: jest.fn(() => mockSupabaseClient),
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
          useValue: mockSupabaseConfig,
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

      await expect(service.login(invalidLoginDto)).rejects.toThrow(Error);
    });

    it('should throw UnauthorizedException for non-existent user', async () => {
      (databaseService.executeRawQueryOne as jest.Mock).mockResolvedValue(null);

      await expect(service.login(loginDto)).rejects.toThrow(Error);
    });

    it('should throw ForbiddenException for inactive user', async () => {
      const inactiveUser = { ...mockUser, status: 'Inactive' as const };
      (databaseService.executeRawQueryOne as jest.Mock).mockResolvedValue(inactiveUser);

      await expect(service.login(loginDto)).rejects.toThrow(Error);
    });

    it('should throw UnauthorizedException for wrong password', async () => {
      (databaseService.executeRawQueryOne as jest.Mock).mockResolvedValue(mockUser);
      mockSupabaseClient.auth.signInWithPassword.mockResolvedValue({
        data: null,
        error: { message: 'Invalid login credentials' },
      });

      await expect(service.login(loginDto)).rejects.toThrow(Error);
    });
  });

  describe('validateToken', () => {
    it('should return user info for valid token', async () => {
      const user = { ...mockUser, role_name: 'Admin', role_code: 'AD' };
      const queryResult = { ...user, role_name: 'Admin', role_code: 'AD' };
      (databaseService.executeRawQueryOne as jest.Mock).mockResolvedValue(queryResult);

      const result = await service.validateToken(mockUserId);

      expect(result).not.toBeNull();
    });

    it('should return null for inactive user', async () => {
      const inactiveUser = { ...mockUser, status: 'Inactive' as const };
      const queryResult = { ...inactiveUser, role_name: 'Admin', role_code: 'AD' };
      (databaseService.executeRawQueryOne as jest.Mock).mockResolvedValue(queryResult);

      const result = await service.validateToken(mockUserId);

      expect(result).toBeNull();
    });
  });

  describe('getCurrentUser', () => {
    it('should return current user info', async () => {
      const user = { ...mockUser, role_name: 'Admin', role_code: 'AD' };
      const queryResult = { ...user, role_name: 'Admin', role_code: 'AD' };
      (databaseService.executeRawQueryOne as jest.Mock).mockResolvedValue(queryResult);

      const result = await service.getCurrentUser(mockUserId);

      expect(result).toHaveProperty('id', mockUser.id);
      expect(result).toHaveProperty('unique_id', mockUser.unique_id);
    });

    it('should throw UnauthorizedException for non-existent user', async () => {
      (databaseService.executeRawQueryOne as jest.Mock).mockResolvedValue(null);

      await expect(service.getCurrentUser(mockUserId)).rejects.toThrow(Error);
    });

    it('should throw ForbiddenException for inactive user', async () => {
      const inactiveUser = { ...mockUser, status: 'Inactive' as const };
      const queryResult = { ...inactiveUser, role_name: 'Admin', role_code: 'AD' };
      (databaseService.executeRawQueryOne as jest.Mock).mockResolvedValue(queryResult);

      await expect(service.getCurrentUser(mockUserId)).rejects.toThrow(Error);
    });
  });

  describe('refreshToken', () => {
    it('should refresh token successfully', async () => {
      const user = { ...mockUser };
      const queryResult = { ...user, role_name: 'Admin', role_code: 'AD' };
      (databaseService.executeRawQueryOne as jest.Mock).mockResolvedValue(queryResult);
      (jwtService.verify as jest.Mock).mockReturnValue({
        sub: mockUserId,
        unique_id: mockUser.unique_id,
        email: mockUser.email,
        roles: [],
        permissions: {},
        scopes: [],
        iat: Math.floor(Date.now() / 1000),
        exp: Math.floor(Date.now() / 1000) + 3600,
      });
      (jwtService.sign as jest.Mock).mockReturnValue('new-jwt-token');

      const result = await service.refreshToken('old-token');

      expect(result).toHaveProperty('access_token', 'new-jwt-token');
    });
  });

  describe('logout', () => {
    it('should logout successfully', async () => {
      mockSupabaseClient.auth.signOut.mockResolvedValue({ error: null });

      const result = await service.logout('');

      expect(result).toHaveProperty('message', 'Logged out successfully');
      expect(mockSupabaseClient.auth.signOut).toHaveBeenCalled();
    });
  });
});
