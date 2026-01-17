import { Test, TestingModule } from '@nestjs/testing';
import { PermissionsService } from '../permissions.service';
import { DatabaseService } from '../../database/database.service';
import { UUID } from 'crypto';

describe('PermissionsService', () => {
  let service: PermissionsService;
  let databaseService: DatabaseService;

  const mockUserId = '123e4567-e89b-12d3-a456-426614174000' as UUID;

  const mockRoles = [
    {
      id: '123e4567-e89b-12d3-a456-426614174002' as UUID,
      name: 'Admin',
      role_code: 'AD',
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
      role_id: mockRoles[0].id,
      scope_type: 'InstituteWide',
    },
  ];

  beforeEach(async () => {
    const module = await Test.createTestingModule({
      providers: [
        PermissionsService,
        {
          provide: DatabaseService,
          useValue: {
            executeRawQuery: jest.fn(),
            executeRawQueryOne: jest.fn(),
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
      (databaseService.executeRawQuery as jest.Mock)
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
      (databaseService.executeRawQuery as jest.Mock)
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
      (databaseService.executeRawQuery as jest.Mock)
        .mockResolvedValueOnce(mockRoles)
        .mockResolvedValueOnce(mockPermissions)
        .mockResolvedValueOnce([]);

      const result = await service.canUserPerformAction(mockUserId, 'STU', 'V');

      expect(result).toBe(true);
    });

    it('should return false if user does not have permission', async () => {
      const noPermissionMockPermissions = mockPermissions.map(p => ({ ...p, is_allowed: false }));

      (databaseService.executeRawQuery as jest.Mock)
        .mockResolvedValueOnce(mockRoles)
        .mockResolvedValueOnce(noPermissionMockPermissions)
        .mockResolvedValueOnce([]);

      const result = await service.canUserPerformAction(mockUserId, 'STU', 'A');

      expect(result).toBe(false);
    });
  });

  describe('getAllowedFields', () => {
    it('should return allowed fields for user', async () => {
      (databaseService.executeRawQuery as jest.Mock)
        .mockResolvedValueOnce(mockRoles)
        .mockResolvedValueOnce(mockPermissions)
        .mockResolvedValueOnce([]);

      const result = await service.getAllowedFields(mockUserId, 'STU', 'V');

      expect(result).toContain('first_name');
      expect(result).toHaveLength(1);
    });

    it('should return empty array if no fields allowed', async () => {
      const noPermissionMockPermissions = mockPermissions.map(p => ({ ...p, is_allowed: false }));

      (databaseService.executeRawQuery as jest.Mock)
        .mockResolvedValueOnce(mockRoles)
        .mockResolvedValueOnce(noPermissionMockPermissions)
        .mockResolvedValueOnce([]);

      const result = await service.getAllowedFields(mockUserId, 'STU', 'V');

      expect(result).toEqual([]);
    });
  });

  describe('canUserAccessData', () => {
    it('should return true for InstituteWide scope', async () => {
      (databaseService.executeRawQuery as jest.Mock)
        .mockResolvedValueOnce(mockRoles)
        .mockResolvedValueOnce([])
        .mockResolvedValueOnce([mockScopes[0]]);

      const result = await service.canUserAccessData(mockUserId, {
        student_id: '123e4567-e89b-12d3-a456-426614174999' as UUID,
      });

      expect(result).toBe(true);
    });

    it('should return true for matching SectionWise scope', async () => {
      const sectionScope = {
        id: '123e4567-e89b-12d3-a456-426614174005' as UUID,
        role_id: mockRoles[0].id,
        scope_type: 'SectionWise',
        section_id: '123e4567-e89b-12d3-a456-426614174006' as UUID,
      };

      (databaseService.executeRawQuery as jest.Mock)
        .mockResolvedValueOnce(mockRoles)
        .mockResolvedValueOnce([])
        .mockResolvedValueOnce([sectionScope]);

      const result = await service.canUserAccessData(mockUserId, {
        section_id: '123e4567-e89b-12d3-a456-426614174006' as UUID,
      });

      expect(result).toBe(true);
    });

    it('should return false for non-matching SectionWise scope', async () => {
      const otherSectionScope = {
        id: '123e4567-e89b-12d3-a456-426614174007' as UUID,
        role_id: mockRoles[0].id,
        scope_type: 'SectionWise',
        section_id: '123e4567-e89b-12d3-a456-426614174006' as UUID,
      };

      (databaseService.executeRawQuery as jest.Mock)
        .mockResolvedValueOnce(mockRoles)
        .mockResolvedValueOnce([])
        .mockResolvedValueOnce([otherSectionScope]);

      const result = await service.canUserAccessData(mockUserId, {
        section_id: '123e4567-e89b-12d3-a456-426614174006' as UUID,
      });

      expect(result).toBe(false);
    });

    it('should return false if user has no scopes', async () => {
      (databaseService.executeRawQuery as jest.Mock)
        .mockResolvedValueOnce(mockRoles)
        .mockResolvedValueOnce([])
        .mockResolvedValueOnce([]);

      const result = await service.canUserAccessData(mockUserId, {
        student_id: '123e4567-e89b-12d3-a456-426614174999' as UUID,
      });

      expect(result).toBe(false);
    });
  });

  describe('checkUserStatus', () => {
    it('should return true for active user', async () => {
      const queryResult = { status: 'Active', unique_id: 'TIME26AD0001' };

      (databaseService.executeRawQueryOne as jest.Mock).mockResolvedValue(queryResult);

      const result = await service.checkUserStatus(mockUserId);

      expect(result).toBe(true);
    });

    it('should return false for inactive user', async () => {
      const queryResult = { status: 'Inactive', unique_id: 'TIME26AD0001' };

      (databaseService.executeRawQueryOne as jest.Mock).mockResolvedValue(queryResult);

      const result = await service.checkUserStatus(mockUserId);

      expect(result).toBe(false);
    });

    it('should throw NotFoundException for non-existent user', async () => {
      (databaseService.executeRawQueryOne as jest.Mock).mockResolvedValue(null);

      await expect(service.checkUserStatus(mockUserId)).rejects.toThrow(Error);
    });
  });
});
