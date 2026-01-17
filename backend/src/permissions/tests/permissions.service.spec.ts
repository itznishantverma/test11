import { Test, TestingModule } from '@nestjs/testing';
import { PermissionsService } from '../permissions.service';
import { DatabaseService } from '../../database/database.service';
import { NotFoundException } from '@nestjs/common';
import { UUID } from 'crypto';

describe('PermissionsService', () => {
  let service: PermissionsService;
  let databaseService: DatabaseService;

  const mockUserId = '123e4567-e89b-12d3-a456-426614174000' as UUID;
  const mockRoleId = '123e4567-e89b-12d3-a456-426614174002' as UUID;

  const mockRoles = [
    {
      id: mockRoleId,
      name: 'Admin',
      role_code: 'AD',
      description: 'Administrator',
    },
  ];

  const mockPermissions = [
    {
      module_code: 'STU',
      action_code: 'V',
      field_name: 'first_name',
      is_allowed: true,
    },
    {
      module_code: 'STU',
      action_code: 'A',
      field_name: 'first_name',
      is_allowed: true,
    },
  ];

  const mockScopes = [
    {
      id: '123e4567-e89b-12d3-a456-426614174003' as UUID,
      role_id: mockRoleId,
      scope_type: 'InstituteWide',
    },
  ];

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      providers: [
        PermissionsService,
        {
          provide: DatabaseService,
          useValue: {
            query: jest.fn(),
            queryOne: jest.fn(),
          },
        },
      ],
    }).compile();

    service = module.get<PermissionsService>(PermissionsService);
    databaseService = module.get<DatabaseService>(DatabaseService);
  });

  afterEach(() => {
    jest.clearAllMocks();
  });

  describe('loadUserPermissions', () => {
    it('should load user permissions successfully', async () => {
      (databaseService.query as jest.Mock)
        .mockResolvedValueOnce(mockRoles)
        .mockResolvedValueOnce(mockPermissions)
        .mockResolvedValueOnce(mockScopes);

      const result = await service.loadUserPermissions(mockUserId);

      expect(result).toHaveProperty('roles');
      expect(result).toHaveProperty('permissions');
      expect(result).toHaveProperty('scopes');
      expect(result.roles).toHaveLength(1);
      expect(result.roles[0].role_code).toBe('AD');
      expect(result.permissions['STU.V.first_name']).toBe(true);
    });

    it('should handle user with no roles', async () => {
      (databaseService.query as jest.Mock)
        .mockResolvedValueOnce([])
        .mockResolvedValueOnce([])
        .mockResolvedValueOnce([]);

      const result = await service.loadUserPermissions(mockUserId);

      expect(result.roles).toHaveLength(0);
      expect(result.permissions).toEqual({});
      expect(result.scopes).toHaveLength(0);
    });
  });

  describe('canUserPerformAction', () => {
    it('should return true if user has permission', async () => {
      (databaseService.query as jest.Mock)
        .mockResolvedValueOnce(mockRoles)
        .mockResolvedValueOnce(mockPermissions)
        .mockResolvedValueOnce([]);

      const result = await service.canUserPerformAction(mockUserId, 'STU', 'V');

      expect(result).toBe(true);
    });

    it('should return false if user does not have permission', async () => {
      (databaseService.query as jest.Mock)
        .mockResolvedValueOnce(mockRoles)
        .mockResolvedValueOnce(mockPermissions)
        .mockResolvedValueOnce([]);

      const result = await service.canUserPerformAction(mockUserId, 'STU', 'D');

      expect(result).toBe(false);
    });
  });

  describe('getAllowedFields', () => {
    it('should return allowed fields for module and action', async () => {
      (databaseService.query as jest.Mock)
        .mockResolvedValueOnce(mockRoles)
        .mockResolvedValueOnce(mockPermissions)
        .mockResolvedValueOnce([]);

      const result = await service.getAllowedFields(mockUserId, 'STU', 'V');

      expect(result).toContain('first_name');
    });

    it('should return empty array if no permissions', async () => {
      (databaseService.query as jest.Mock)
        .mockResolvedValueOnce([])
        .mockResolvedValueOnce([])
        .mockResolvedValueOnce([]);

      const result = await service.getAllowedFields(mockUserId, 'STU', 'V');

      expect(result).toHaveLength(0);
    });
  });

  describe('canUserAccessData', () => {
    it('should return true for InstituteWide scope', async () => {
      (databaseService.query as jest.Mock)
        .mockResolvedValueOnce(mockRoles)
        .mockResolvedValueOnce([])
        .mockResolvedValueOnce([
          {
            id: '123e4567-e89b-12d3-a456-426614174003' as UUID,
            role_id: mockRoleId,
            scope_type: 'InstituteWide',
          },
        ]);

      const result = await service.canUserAccessData(mockUserId, {});

      expect(result).toBe(true);
    });

    it('should return true for SectionWise scope matching', async () => {
      const sectionId = '123e4567-e89b-12d3-a456-426614174004' as UUID;

      (databaseService.query as jest.Mock)
        .mockResolvedValueOnce(mockRoles)
        .mockResolvedValueOnce([])
        .mockResolvedValueOnce([
          {
            id: '123e4567-e89b-12d3-a456-426614174003' as UUID,
            role_id: mockRoleId,
            scope_type: 'SectionWise',
            section_id: sectionId,
          },
        ]);

      const result = await service.canUserAccessData(mockUserId, { section_id: sectionId });

      expect(result).toBe(true);
    });

    it('should return false for SectionWise scope not matching', async () => {
      const sectionId = '123e4567-e89b-12d3-a456-426614174004' as UUID;
      const otherSectionId = '123e4567-e89b-12d3-a456-426614174005' as UUID;

      (databaseService.query as jest.Mock)
        .mockResolvedValueOnce(mockRoles)
        .mockResolvedValueOnce([])
        .mockResolvedValueOnce([
          {
            id: '123e4567-e89b-12d3-a456-426614174003' as UUID,
            role_id: mockRoleId,
            scope_type: 'SectionWise',
            section_id: otherSectionId,
          },
        ]);

      const result = await service.canUserAccessData(mockUserId, { section_id: sectionId });

      expect(result).toBe(false);
    });

    it('should return false if no scopes defined', async () => {
      (databaseService.query as jest.Mock)
        .mockResolvedValueOnce([])
        .mockResolvedValueOnce([])
        .mockResolvedValueOnce([]);

      const result = await service.canUserAccessData(mockUserId, {});

      expect(result).toBe(false);
    });
  });

  describe('checkUserStatus', () => {
    it('should return true for active user', async () => {
      (databaseService.queryOne as jest.Mock).mockResolvedValue({
        status: 'Active',
        unique_id: 'TIME26AD0001',
      });

      const result = await service.checkUserStatus(mockUserId);

      expect(result).toBe(true);
    });

    it('should return false for inactive user', async () => {
      (databaseService.queryOne as jest.Mock).mockResolvedValue({
        status: 'Inactive',
        unique_id: 'TIME26AD0001',
      });

      const result = await service.checkUserStatus(mockUserId);

      expect(result).toBe(false);
    });

    it('should throw NotFoundException for non-existent user', async () => {
      (databaseService.queryOne as jest.Mock).mockResolvedValue(null);

      await expect(service.checkUserStatus(mockUserId)).rejects.toThrow(NotFoundException);
    });
  });
});
