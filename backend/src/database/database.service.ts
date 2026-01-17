import { Injectable, Logger } from '@nestjs/common';
import { SupabaseClient } from '@supabase/supabase-js';
import { SupabaseConfig } from '../config/supabase.config';

@Injectable()
export class DatabaseService {
  private readonly logger = new Logger(DatabaseService.name);
  private client: SupabaseClient;

  constructor(private readonly supabaseConfig: SupabaseConfig) {
    this.client = this.supabaseConfig.getClient();
  }

  private getClient(): SupabaseClient {
    return this.client;
  }

  async executeRawQuery<T = any>(sql: string, params?: any[]): Promise<T[]> {
    try {
      const supabase = this.getClient();
      
      this.logger.debug(`Executing raw query: ${sql}`);
      
      const { data, error } = await supabase.rpc('execute_raw_sql', {
        sql_query: sql,
        sql_params: params || [],
      });

      if (error) {
        this.logger.error(`Raw query failed: ${error.message}`);
        throw new Error(`Database query failed: ${error.message}`);
      }

      return (data as T[]) || [];
    } catch (error) {
      this.logger.error(`Query execution failed`, error);
      throw error;
    }
  }

  async executeRawQueryOne<T = any>(sql: string, params?: any[]): Promise<T | null> {
    const results = await this.executeRawQuery<T>(sql, params);
    return results.length > 0 ? results[0] : null;
  }

  async insert(table: string, data: Record<string, any>): Promise<any> {
    try {
      const supabase = this.getClient();
      const { data: result, error } = await supabase
        .from(table)
        .insert(data)
        .select()
        .single();

      if (error) {
        throw new Error(`Insert failed: ${error.message}`);
      }

      return result;
    } catch (error) {
      this.logger.error(`Insert into ${table} failed`, error);
      throw error;
    }
  }

  async update(table: string, id: string, data: Record<string, any>): Promise<any> {
    try {
      const supabase = this.getClient();
      const { data: updateResult, error } = await supabase
        .from(table)
        .update(data)
        .eq('id', id)
        .select()
        .single();

      if (error) {
        throw new Error(`Update failed: ${error.message}`);
      }

      return updateResult;
    } catch (error) {
      this.logger.error(`Update ${table} with id ${id} failed`, error);
      throw error;
    }
  }

  async delete(table: string, id: string): Promise<void> {
    try {
      const supabase = this.getClient();
      const { error } = await supabase.from(table).delete().eq('id', id);

      if (error) {
        throw new Error(`Delete failed: ${error.message}`);
      }
    } catch (error) {
      this.logger.error(`Delete from ${table} with id ${id} failed`, error);
      throw error;
    }
  }

  async findByField<T = any>(table: string, field: string, value: any): Promise<T[]> {
    try {
      const supabase = this.getClient();
      const { data, error } = await supabase
        .from(table)
        .select('*')
        .eq(field, value);

      if (error) {
        throw new Error(`Query failed: ${error.message}`);
      }

      return (data as T[]) || [];
    } catch (error) {
      this.logger.error(`Find by field ${field} in ${table} failed`, error);
      throw error;
    }
  }

  async findOneByField<T = any>(table: string, field: string, value: any): Promise<T | null> {
    const results = await this.findByField<T>(table, field, value);
    return results.length > 0 ? results[0] : null;
  }
}
