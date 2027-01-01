package org.traccar.client

import android.content.Context
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import app.cash.sqldelight.driver.android.AndroidSqliteDriver
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.*
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.traccar.client.db.Database
import java.util.UUID

/** Synthetic, isolated SQLite only. Never opens the live tracker database. */
@RunWith(AndroidJUnit4::class)
class PositionQueuePersistenceTest {
    private lateinit var context: Context
    private lateinit var name: String

    private val first = Position(latitude = 1.25, longitude = 2.5,
        accuracy = 3.0, time = 1000L, altitude = 4.0, speed = 5.0,
        bearing = 6.0, battery = 75, charging = false)
    private val second = Position(time = 2000L, battery = 80, charging = true)

    @Before
    fun setup() {
        context = InstrumentationRegistry.getInstrumentation().targetContext
        name = "test-position-queue-${UUID.randomUUID()}.db"
        assertFalse(context.getDatabasePath(name).exists())
    }

    @After
    fun cleanup() {
        check(name.startsWith("test-position-queue-"))
        context.deleteDatabase(name)
    }

    private suspend fun withQueue(action: suspend (DatabaseQueue) -> Unit) {
        check(name.startsWith("test-position-queue-"))
        val driver = AndroidSqliteDriver(Database.Schema, context, name)
        try {
            action(DatabaseQueue(driver))
        } finally {
            driver.close()
        }
    }

    @Test
    fun committedRowsSurviveDriverReopen() = runBlocking {
        withQueue { queue ->
            assertEquals(0L, queue.count())
            assertNull(queue.peek())
            queue.enqueue(first)
            queue.enqueue(second)
            assertEquals(2L, queue.count())
        }
        withQueue { queue ->
            assertEquals(2L, queue.count())
            assertEquals(first, queue.peek())
            queue.removeFirst()
            assertEquals(second, queue.peek())
            assertEquals(1L, queue.count())
        }
        withQueue { queue ->
            assertEquals(1L, queue.count())
            assertEquals(second, queue.peek())
        }
    }

    @Test
    fun duplicatePositionsRemainIndependentFifoRows() = runBlocking {
        withQueue { queue ->
            queue.enqueue(first)
            queue.enqueue(first)
            queue.enqueue(second)
        }
        withQueue { queue ->
            assertEquals(3L, queue.count())
            assertEquals(first, queue.peek())
            queue.removeFirst()
            assertEquals(2L, queue.count())
            assertEquals(first, queue.peek())
        }
        withQueue { queue ->
            queue.removeFirst()
            assertEquals(second, queue.peek())
            queue.removeFirst()
            assertEquals(0L, queue.count())
            assertNull(queue.peek())
        }
        withQueue { queue ->
            assertEquals(0L, queue.count())
            assertNull(queue.peek())
        }
    }
}
