import { Test, TestingModule } from '@nestjs/testing';
import { AuthController } from '../auth.controller';
import { AuthService } from '../auth.service';
import { JwtAuthGuard } from '../guards/jwt-auth.guard';
import { LoginDto } from '../dto/login.dto';
import { ExecutionContext } from '@nestjs/common';
import { JwtPayload } from '../../common/types/user.types';
import { v4 as uuidv4 } from 'uuid';

describe('AuthController', () => {
  let controller: AuthController;
  let service: AuthService;
  let mockAuthGuard: JwtAuthGuard;

  const mockUser: JwtPayload = {
    sub: uuidv4(),
    unique_id: 'TIME26AD0001',
    email: 'admin@example.com',
    roles: [{ id: uuidv4(), name: 'Admin', role_code: 'AD' }],
    permissions: { 'STU.V.first_name': true },
    scopes: [],
    iat: Math.floor(Date.now() / 1000),
    exp: Math.floor(Date.now() / 1000) + 3600,
  };

  beforeEach(async () => {
    mockAuthGuard = {
      canActivate: jest.fn((context: ExecutionContext) => {
        const request = context.switchToHttp().getRequest();
        request.user = mockUser;
        return true;
      }),
    } as any;

    const module: TestingModule = await Test.createTestingModule({
      controllers: [AuthController],
      providers: [
        {
          provide: AuthService,
          useValue: {
            login: jest.fn(),
            getCurrentUser: jest.fn(),
            refreshToken: jest.fn(),
            logout: jest.fn(),
          },
        },
      ],
    })
      .overrideGuard(JwtAuthGuard)
      .useValue(mockAuthGuard)
      .compile();

    controller = module.get<AuthController>(AuthController);
    service = module.get<AuthService>(AuthService);
  });

  afterEach(() => {
    jest.clearAllMocks();
  });

  describe('login', () => {
    it('should login successfully', async () => {
      const loginDto: LoginDto = {
        unique_id: 'TIME26AD0001',
        password: 'password123',
      };

      const mockAuthResponse = {
        access_token: 'jwt-token',
        user: {
          id: mockUser.sub,
          unique_id: mockUser.unique_id,
          name: 'Admin User',
          email: mockUser.email,
          roles: mockUser.roles,
          status: 'Active',
        },
      };

      (service.login as jest.Mock).mockResolvedValue(mockAuthResponse);

      const result = await controller.login(loginDto);

      expect(result).toEqual(mockAuthResponse);
      expect(service.login).toHaveBeenCalledWith(loginDto);
    });
  });

  describe('getMe', () => {
    it('should return current user info', async () => {
      const mockUserInfo = {
        id: mockUser.sub,
        unique_id: mockUser.unique_id,
        name: 'Admin User',
        email: mockUser.email,
        roles: mockUser.roles,
        status: 'Active' as const,
      };

      (service.getCurrentUser as jest.Mock).mockResolvedValue(mockUserInfo);

      const result = await controller.getMe(mockUser);

      expect(result.success).toBe(true);
      expect(result.data).toEqual(mockUserInfo);
      expect(result.timestamp).toBeDefined();
      expect(service.getCurrentUser).toHaveBeenCalledWith(mockUser.sub);
    });
  });

  describe('refresh', () => {
    it('should refresh token', async () => {
      const mockTokenResponse = {
        access_token: 'new-jwt-token',
      };

      (service.refreshToken as jest.Mock).mockResolvedValue(mockTokenResponse);

      const result = await controller.refresh(mockUser);

      expect(result.success).toBe(true);
      expect(result.data).toEqual(mockTokenResponse);
      expect(service.refreshToken).toHaveBeenCalledWith(mockUser.sub);
    });
  });

  describe('logout', () => {
    it('should logout successfully', async () => {
      const mockLogoutResponse = {
        message: 'Logged out successfully',
      };

      (service.logout as jest.Mock).mockResolvedValue(mockLogoutResponse);

      const result = await controller.logout();

      expect(result.success).toBe(true);
      expect(result.data).toEqual(mockLogoutResponse);
      expect(service.logout).toHaveBeenCalled();
    });
  });
});
