import { appendFile, mkdir } from 'node:fs/promises';
import path from 'node:path';
import { prisma } from '@/lib/prisma';

export async function logAppError(
  context: string,
  error: unknown,
  metadata?: Record<string, unknown>
) {
  const errorMessage = error instanceof Error ? error.message : String(error);
  const stackTrace = error instanceof Error ? error.stack ?? null : null;
  const logEntry = {
    source: context,
    error_message: errorMessage,
    stack_trace: stackTrace,
    metadata,
    created_at: new Date().toISOString(),
  };
  const logDirectory = path.join(process.cwd(), 'logs');

  await mkdir(logDirectory, { recursive: true });
  await appendFile(
    path.join(logDirectory, 'error.log'),
    `${JSON.stringify(logEntry)}\n`,
    'utf8'
  );

  try {
    await prisma.$executeRaw`
      INSERT INTO error_logs (source, error_message, stack_trace, created_at)
      VALUES (${context}, ${errorMessage}, ${stackTrace}, NOW())
    `;
  } catch (databaseError) {
    console.error('Failed to write application error to the database', databaseError);
  }
}
