import { Logger } from '@nestjs/common';

const INSTITUTE_CODE_LENGTH = 4;
const YEAR_LENGTH = 2;
const MIN_ROLE_CODE_LENGTH = 1;
const MAX_ROLE_CODE_LENGTH = 3;
const SERIAL_LENGTH = 4;
const TOTAL_LENGTH =
  INSTITUTE_CODE_LENGTH + YEAR_LENGTH + MAX_ROLE_CODE_LENGTH + SERIAL_LENGTH;

export interface ParsedUniqueId {
  instituteCode: string;
  year: number;
  roleCode: string;
  serial: number;
}

export class UniqueIdUtil {
  private static readonly logger = new Logger(UniqueIdUtil.name);

  static generateUniqueId(roleCode: string, year?: number, random?: number): string {
    const instituteCode = process.env.INSTITUTE_CODE || 'TIME';
    
    if (instituteCode.length !== INSTITUTE_CODE_LENGTH) {
      throw new Error(`Institute code must be exactly ${INSTITUTE_CODE_LENGTH} characters`);
    }

    if (roleCode.length < MIN_ROLE_CODE_LENGTH || roleCode.length > MAX_ROLE_CODE_LENGTH) {
      throw new Error(`Role code must be between ${MIN_ROLE_CODE_LENGTH} and ${MAX_ROLE_CODE_LENGTH} characters`);
    }

    const currentYear = year || new Date().getFullYear().toString().slice(-2);
    const serialNumber = random || Math.floor(Math.random() * 10000);
    const serial = serialNumber.toString().padStart(SERIAL_LENGTH, '0');

    return `${instituteCode}${currentYear}${roleCode}${serial}`;
  }

  static parseUniqueId(uniqueId: string): ParsedUniqueId {
    if (!this.isValidUniqueIdFormat(uniqueId)) {
      throw new Error(`Invalid unique_id format: ${uniqueId}`);
    }

    const instituteCode = uniqueId.substring(0, INSTITUTE_CODE_LENGTH);
    const yearStr = uniqueId.substring(INSTITUTE_CODE_LENGTH, INSTITUTE_CODE_LENGTH + YEAR_LENGTH);
    const year = parseInt(`20${yearStr}`, 10);

    const remaining = uniqueId.substring(INSTITUTE_CODE_LENGTH + YEAR_LENGTH);
    const roleCode = remaining.substring(0, remaining.length - SERIAL_LENGTH);
    const serial = parseInt(remaining.substring(remaining.length - SERIAL_LENGTH), 10);

    return {
      instituteCode,
      year,
      roleCode,
      serial,
    };
  }

  static isValidUniqueIdFormat(uniqueId: string): boolean {
    if (!uniqueId || typeof uniqueId !== 'string') {
      return false;
    }

    if (uniqueId.length < TOTAL_LENGTH - 2 || uniqueId.length > TOTAL_LENGTH) {
      return false;
    }

    const instituteCode = uniqueId.substring(0, INSTITUTE_CODE_LENGTH);
    const yearStr = uniqueId.substring(INSTITUTE_CODE_LENGTH, INSTITUTE_CODE_LENGTH + YEAR_LENGTH);
    const remaining = uniqueId.substring(INSTITUTE_CODE_LENGTH + YEAR_LENGTH);
    const serialStr = remaining.substring(remaining.length - SERIAL_LENGTH);

    if (!/^[A-Z]{4}$/.test(instituteCode)) {
      return false;
    }

    if (!/^\d{2}$/.test(yearStr)) {
      return false;
    }

    if (remaining.length - SERIAL_LENGTH < MIN_ROLE_CODE_LENGTH) {
      return false;
    }

    if (!/^[A-Z]{1,3}$/.test(remaining.substring(0, remaining.length - SERIAL_LENGTH))) {
      return false;
    }

    if (!/^\d{4}$/.test(serialStr)) {
      return false;
    }

    return true;
  }

  static convertToEmail(uniqueId: string, domain: string = process.env.AUTH_EMAIL_DOMAIN || 'example.com'): string {
    if (!this.isValidUniqueIdFormat(uniqueId)) {
      throw new Error(`Invalid unique_id format: ${uniqueId}`);
    }

    return `${uniqueId.toLowerCase()}@${domain}`;
  }

  static extractRoleCode(uniqueId: string): string {
    const parsed = this.parseUniqueId(uniqueId);
    return parsed.roleCode;
  }
}
