package org.traccar.client

import android.os.Process
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import app.cash.sqldelight.driver.android.AndroidSqliteDriver
import kotlinx.coroutines.runBlocking
import org.junit.Assert.*
import org.junit.Assume.assumeTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.traccar.client.db.Database
import java.io.File
import java.io.FileOutputStream

/** Synthetic queue on disposable emulator only. Never opens tracker.db. */
@RunWith(AndroidJUnit4::class)
class PositionQueueProcessDeathTest {
    private val context = InstrumentationRegistry.getInstrumentation().targetContext
    private val arguments = InstrumentationRegistry.getArguments()
    private val nonce = arguments.getString("queueNonce").orEmpty()
    private val phase = arguments.getString("queuePhase").orEmpty()
    private val name get() = "test-queue-death-$nonce.db"
    private val marker get() = File(context.filesDir, "test-queue-death-$nonce.ready")
    private val first = Position(latitude = 1.25, longitude = 2.5,
        accuracy = 3.0, time = 1000L, altitude = 4.0, speed = 5.0,
        bearing = 6.0, battery = 75, charging = false)
    private val second = Position(time = 2000L, battery = 80, charging = true)

    private fun requirePhase(expected: String) {
        assumeTrue("Explicit host harness phase required", phase == expected)
        assertTrue("Invalid synthetic nonce", Regex("[a-f0-9]{32}").matches(nonce))
    }

    @Test
    fun stageCommittedQueueAndHold() = runBlocking {
        requirePhase("stage")
        assertFalse(marker.exists())
        assertFalse(context.getDatabasePath(name).exists())
        val driver = AndroidSqliteDriver(Database.Schema, context, name)
        try {
            val queue = DatabaseQueue(driver)
            queue.enqueue(first)
            queue.enqueue(first)
            queue.enqueue(second)
            assertEquals(3L, queue.count())
            assertEquals(first, queue.peek())
            val temporary = File(marker.parentFile, marker.name + ".tmp")
            FileOutputStream(temporary).use {
                it.write(Process.myPid().toString().toByteArray(Charsets.UTF_8))
                it.fd.sync()
            }
            assertTrue(temporary.renameTo(marker))
            // Do not close the driver before the host kills this process.
            Thread.sleep(120_000)
            fail("Host failed to stop the staged process")
        } finally {
            driver.close()
        }
    }

    @Test
    fun recoverCommittedQueueInNewProcess() = runBlocking {
        requirePhase("recover")
        assertTrue(marker.isFile)
        assertNotEquals(marker.readText().trim().toInt(), Process.myPid())
        assertTrue(context.getDatabasePath(name).isFile)
        val driver = AndroidSqliteDriver(Database.Schema, context, name)
        try {
            val queue = DatabaseQueue(driver)
            assertEquals(3L, queue.count())
            for ((index, position) in listOf(first, first, second).withIndex()) {
                assertEquals(position, queue.peek())
                queue.removeFirst()
                assertEquals((2 - index).toLong(), queue.count())
            }
            assertNull(queue.peek())
        } finally {
            driver.close()
        }
        val reopened = AndroidSqliteDriver(Database.Schema, context, name)
        try {
            val queue = DatabaseQueue(reopened)
            assertEquals(0L, queue.count())
            assertNull(queue.peek())
        } finally {
            reopened.close()
        }
        assertTrue(context.deleteDatabase(name))
        assertTrue(marker.delete())
    }
}
