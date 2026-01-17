import { UUID } from 'crypto';

export type UserStatus = 'Active' | 'Inactive' | 'Suspended' | 'Deactivated';

export interface User {
  id: UUID;
  auth_user_id: UUID;
  unique_id: string;
  first_name: string;
  middle_name?: string;
  last_name: string;
  email: string;
  phone?: string;
  role_id: UUID;
  status: UserStatus;
  created_by?: UUID;
  created_at: Date;
  updated_at: Date;
}

export interface Role {
  id: UUID;
  name: string;
  role_code: string;
  description?: string;
}

export interface RoleScope {
  id: UUID;
  role_id: UUID;
  scope_type: 'InstituteWide' | 'ClassWise' | 'SectionWise' | 'SubjectWise' | 'OwnedData';
  class_id?: UUID;
  section_id?: UUID;
  subject_id?: UUID;
}

export interface JwtPayload {
  sub: UUID;
  unique_id: string;
  email: string;
  roles: Role[];
  permissions: Record<string, boolean>;
  scopes: RoleScope[];
  iat: number;
  exp: number;
}

export interface UserPermissions {
  roles: Role[];
  permissions: Record<string, boolean>;
  scopes: RoleScope[];
}

export interface UserInfo {
  id: UUID;
  unique_id: string;
  name: string;
  email: string;
  roles: Role[];
  status: UserStatus;
}
