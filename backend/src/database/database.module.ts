import { Module, Global } from '@nestjs/common';
import { DatabaseService } from './database.service';
import { SupabaseConfig } from '../config/supabase.config';

@Global()
@Module({
  providers: [DatabaseService, SupabaseConfig],
  exports: [DatabaseService, SupabaseConfig],
})
export class DatabaseModule {}
