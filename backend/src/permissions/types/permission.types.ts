import { UUID } from 'crypto';

export interface Permission {
  module_code: string;
  action_code: string;
  field_name: string;
  is_allowed: boolean;
}

export interface PermissionCheckResult {
  allowed: boolean;
  reason?: string;
}

export interface ScopeAccessTarget {
  section_id?: UUID;
  subject_id?: UUID;
  student_id?: UUID;
  teacher_id?: UUID;
}
